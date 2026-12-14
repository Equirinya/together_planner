import 'dart:async';

import 'package:flutter/material.dart';
import 'package:couple_planner/features/recipes/servings.dart';
import 'package:flutter/cupertino.dart';

import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:couple_planner/features/ingredients/models/ingredients.dart'
    show kDefaultUnitId;
import 'package:couple_planner/core/language.dart';
import 'package:couple_planner/features/ingredients/services/units_cache.dart' show UnitsCache;
import 'package:couple_planner/features/ingredients/models/categories.dart' show categoryRank;
import 'package:couple_planner/features/recipes/widgets/ingredient_row_tile.dart';
import 'package:couple_planner/features/ingredients/widgets/quantity_editor.dart'
    show decimalInputFormatter, parseDecimal;
import 'package:couple_planner/core/firebase.dart';
import 'package:couple_planner/features/recipes/services/recipe_localization.dart';

/// Immutable snapshot of a recipe ingredient used to (pre)load the shopping
/// list dialog: id, localised name, base quantities, default add flag and
/// category. Kept separate from [_IngRow] so cached preloads stay pristine
/// across repeated drags while each dialog gets its own mutable rows.
/// Whether a recipe ingredient is plain water, which nobody buys for a
/// recipe. Goes by the matched ingredient's English name, or by the recipe's
/// own word when it is not matched yet. "Mineralwasser" is something you buy
/// and stays a normal ingredient.
bool isWater(String name, Map<String, dynamic>? ingredient) {
  const words = {'water', 'wasser', 'tap water', 'leitungswasser', 'eau', 'agua', 'acqua'};
  final english = ((ingredient?['name'] as Map?)?['en'] ?? '').toString().trim().toLowerCase();
  return words.contains(english) || words.contains(name.trim().toLowerCase());
}

/// [quantity] one +/– tap up ([direction] 1) or down (-1), each amount in the
/// unit it is shown in (see [UnitsCache.step]): 1,5 kg goes to 1,75 kg rather
/// than to 1501 g, which still reads as 1,5 kg.
Map<String, num?> stepQuantity(Map<String, num?> quantity, int direction) {
  final out = <String, num?>{};
  quantity.forEach((unitId, amount) {
    if (amount == null) {
      out[unitId] = null;
      return;
    }
    final (next, id) = UnitsCache.instance.step(amount, unitId, direction);
    out[id ?? unitId] = (out[id ?? unitId] ?? 0) + next;
  });
  return out;
}

/// Whether the list item [data] is the active item that [name] and
/// [description] should be added to: not ticked off, same name (ignoring
/// case, like a typed add) and same note.
bool isSameListItem(Map<String, dynamic> data, String name, String description) =>
    data['doneAt'] == null &&
    (data['displayName'] ?? '').toString().toLowerCase() == name.toLowerCase() &&
    (data['description'] ?? '').toString() == description;

class IngPreload {
  final String id;
  final String name;
  final String description;
  final Map<String, num?> base;
  final bool added;
  final String category;
  final String unit; // default unit to seed a quantity from when there is none
  const IngPreload(this.id, this.name, this.description, this.base, this.added,
      this.category, this.unit);
}

class _IngRow {
  final String id;
  final String name;
  final String description;
  final Map<String, num?> base; // amounts at the recipe's base servings
  Map<String, num?> cur; // amounts scaled to the current servings selector
  bool added;
  final String category;
  final String unit; // default unit to seed a quantity from when there is none

  _IngRow(this.id, this.name, this.description, this.base, this.added,
      this.category, this.unit)
      : cur = Map.of(base);
}

class AddToShoppingListDialog extends StatefulWidget {
  final DocumentReference<Map<String, dynamic>> group;
  final String recipeId;
  final DocumentReference<Map<String, dynamic>> planRef;
  // How many servings the recipe's stored amounts are for. A double: a base
  // like 0.5 is real, and rounding it before scaling would double every amount.
  // The selector starts at it, rounded to a whole count of at least 1.
  final double baseServings;
  final List<IngPreload> preloadedRows;

  const AddToShoppingListDialog({
    super.key,
    required this.group,
    required this.recipeId,
    required this.planRef,
    required this.baseServings,
    required this.preloadedRows,
  });

  @override
  State<AddToShoppingListDialog> createState() => AddToShoppingListDialogState();
}

class AddToShoppingListDialogState extends State<AddToShoppingListDialog> {
  bool saving = false;
  late final double _initialServings =
      widget.baseServings < 1 ? 1 : widget.baseServings.roundToDouble();
  // A double: the portions sheet can set 2.5, or whatever count makes one
  // ingredient come out at the amount typed there.
  late double servings = _initialServings;
  final List<_IngRow> _rows = [];

  /// True once the selector's serving count has been written to the plan (by
  /// [_submit]'s batch), so [dispose] doesn't write it a second time.
  bool _servingsPersisted = false;

  @override
  void initState() {
    super.initState();
    for (final p in widget.preloadedRows) {
      _rows.add(_IngRow(
          p.id, p.name, p.description, p.base, p.added, p.category, p.unit));
    }
    _rescale();
  }

  /// The cooking plan was created with the recipe's own default serving count,
  /// so a change made in this dialog has to be written back — otherwise the
  /// plan would keep showing the default while its ingredient quantities were
  /// scaled to something else. Done in [dispose] (fire-and-forget, no context
  /// needed) so every way of leaving the dialog is covered: "Skip", the
  /// barrier, and the system back gesture alike. The "Add" path writes it in
  /// [_submit]'s batch instead and sets [_servingsPersisted] to skip this.
  @override
  void dispose() {
    if (!_servingsPersisted && servings != _initialServings) {
      widget.planRef.update({'servings': servingsForStore(servings)}).ignore();
    }
    super.dispose();
  }

  /// Loads the shopping-list rows for [recipeId]: each recipe ingredient with
  /// its base quantity, localised name, category and a default add/skip flag.
  /// Extracted so it can be kicked off as soon as a recipe drag starts and
  /// reused when the dialog opens. Returns an empty list when there are none.
  static Future<List<IngPreload>> loadRows(
      DocumentReference<Map<String, dynamic>> group,
      String recipeId, {
      String? lang,
      }) async {
    final effectiveLang = lang ?? LanguageService.instance.code.value;
    // Kick off the independent reads concurrently: the units cache, the
    // recipe's ingredients, and the recipe's past cooking plans.
    final unitsFuture = UnitsCache.instance.ensureLoaded();
    final ingFuture = group
        .collection('recipes')
        .doc(recipeId)
        .collection('ingredients')
        .get();
    final pastFuture = group
        .collection('cooking_plan')
        .where('recipe', isEqualTo: recipeId)
        .get();

    final ingSnap = await ingFuture;
    if (ingSnap.docs.isEmpty) return const <IngPreload>[];

    // Determine per-ingredient add/skip preference from up to 5 past plans.
    // Only plans that actually went through the ingredient-adding flow carry a
    // signal: those have an itemIds field (an empty array when nothing was
    // added). Plans from older app versions — and plans where the add dialog
    // was skipped — have no itemIds field at all and are excluded, so they
    // don't dilute the majority calculation.
    final pastSnap = await pastFuture;
    final past = pastSnap.docs
        .where((d) => d.data().containsKey('itemIds'))
        .toList()
      ..sort((a, b) =>
          (b['plannedFor'] as Timestamp).compareTo(a['plannedFor'] as Timestamp));
    final recent = past.take(5).toList();

    // Past plans record the shopping-list item ids they contributed to
    // (itemIds), so resolve each item back to its ingredientId. Items removed
    // since are simply skipped.
    final allItemIds = <String>{
      for (final p in recent)
        ...List<String>.from(p.data()['itemIds'] ?? const []),
    };
    final itemToIng = <String, String>{};
    await Future.wait(allItemIds.map((itemId) async {
      final snap = await group.collection('shopping_list').doc(itemId).get();
      final ingId = snap.data()?['ingredientId'];
      if (ingId != null) itemToIng[itemId] = ingId.toString();
    }));
    final recentAdded = <Set<String>>[
      for (final p in recent)
        {
          for (final itemId in List<String>.from(p.data()['itemIds'] ?? const []))
            if (itemToIng.containsKey(itemId)) itemToIng[itemId]!,
        },
    ];

    // Fetch every ingredient's master document in parallel rather than one at a
    // time. Future.wait preserves order, so the rows stay in recipe order.
    final preload = await Future.wait(ingSnap.docs.map((ing) async {
      final id = ing['ingredientId'].toString();

      final ingDoc =
      await firestore.collection('ingredients').doc(id).get();
      final ingData = ingDoc.data();
      final category = (ingData?['category'] ?? '').toString();
      final rawUnit = (ingData?['defaultUnit'] ?? '').toString();
      final unit = rawUnit.isEmpty ? kDefaultUnitId : rawUnit;
      // The recipe's own name and note go onto the list ("Dosentomaten",
      // "Tomaten · gestückelt"), in the app language when the recipe has a
      // translation for it. The matched ingredient's base name ("Tomaten") is
      // only the fallback for an ingredient without a name of its own.
      final localized = localizeIngredientData(ing.data(), effectiveLang);
      final ownName = (localized['displayName'] ?? '').toString();
      final masterName = (ingData?['name'] as Map?)?[effectiveLang]?.toString();
      final name = ownName.isNotEmpty ? ownName : masterName ?? id;
      final description = (localized['description'] ?? '').toString();

      // A quantity map with a real amount is used as-is (a null amount for a
      // present unit is treated as 1). A missing, empty, or zero quantity is
      // kept as no quantity — the ingredient is still added to the shopping
      // list, just without an amount.
      final base = <String, num?>{};
      final rawQuantity = ing.data()['quantity'] as Map?;
      if (rawQuantity != null && rawQuantity.isNotEmpty) {
        rawQuantity.forEach(
              (k, v) => base[k.toString()] = v == null ? 1 : v as num,
        );
      }

      final bool added;
      if (recent.isEmpty) {
        // First time: add everything except spices/herbs, condiments/sauces
        // and water. After that the recent plans decide, as below.
        added = category != 'spices_and_herbs' &&
            category != 'condiments_and_sauces' &&
            !isWater(name, ingData);
      } else {
        // Majority of the last 5 plans; ties favour adding.
        final addCount = recentAdded.where((s) => s.contains(id)).length;
        added = addCount * 2 >= recent.length;
      }
      return IngPreload(id, name, description, base, added, category, unit);
    }).toList());

    await unitsFuture;
    return preload;
  }

  Future<void> _openPortionsSheet() async {
    final picked = await showModalBottomSheet<double>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _PortionsSheet(
        servings: servings,
        baseServings: widget.baseServings,
        rows: [for (final r in _rows) (name: r.name, base: r.base)],
        lang: LanguageService.instance.code.value,
      ),
    );
    if (picked == null || !mounted) return;
    setState(() {
      servings = picked;
      _rescale();
    });
  }

  void _rescale() {
    for (final row in _rows) {
      row.cur = scaleQuantity(row.base, widget.baseServings, servings);
    }
  }

  Future<void> _submit() async {
    setState(() => saving = true);
    // Record which shopping-list items this plan contributed to, and how much,
    // as parallel arrays on the plan document (replaces the old
    // added_ingredients subcollection). The arrays are always written here —
    // empty when nothing was added — so the plan is marked as having gone
    // through the add flow. Skipped plans (and plans from older app versions)
    // keep these fields absent instead, and are ignored by the heuristic.
    // Collect the kept rows (with their positive amounts, if any), then look up
    // their existing shopping-list entries in parallel (reads can't go in a
    // batch). A kept row with no positive amount is added without a quantity.
    final pending = <(_IngRow, Map<String, num>)>[];
    for (final row in _rows.where((r) => r.added)) {
      final q = <String, num>{};
      row.cur.forEach((k, v) {
        if (v != null && v > 0) q[k] = v;
      });
      // In g and ml, so it adds up with what is already on the list.
      pending.add((row, UnitsCache.instance.inSmallUnits(q)));
    }
    final existing = await Future.wait([
      for (final p in pending)
        widget.group
            .collection('shopping_list')
            .where('ingredientId', isEqualTo: p.$1.id)
            .get(),
    ]);

    // Apply every shopping-list write and the plan update as one atomic batch.
    final batch = firestore.batch();
    final itemIds = <String>[];
    final quantities = <Map<String, num>>[];
    for (int i = 0; i < pending.length; i++) {
      final row = pending[i].$1;
      final q = pending[i].$2;
      // Ignore completed entries: merge only into an active one, otherwise
      // create a fresh item so the ingredient reappears on the list. Merge
      // only when the display name and description match too — same
      // ingredientId with a different name/description is a distinct item and
      // must not be lumped together.
      final active = existing[i].docs
          .where((d) => isSameListItem(d.data(), row.name, row.description))
          .toList();
      final DocumentReference<Map<String, dynamic>> itemRef;
      if (active.isNotEmpty) {
        itemRef = active.first.reference;
        // In g and ml on both sides, so 4 kg plus 500 g is 4,5 kg and not
        // a second amount next to the first.
        final sum = UnitsCache.instance.addAmounts(active.first['quantity'], q);
        batch.update(itemRef, {'quantity': sum.isEmpty ? null : sum});
      } else {
        itemRef = widget.group.collection('shopping_list').doc();
        batch.set(itemRef, {
          'ingredientId': row.id,
          'displayName': row.name,
          'description': row.description,
          'createdAt': FieldValue.serverTimestamp(),
          'quantity': q.isEmpty ? null : q,
          'doneAt': null,
          'category': row.category,
        });
      }
      itemIds.add(itemRef.id);
      quantities.add(q);
    }
    // `servings` goes in the same batch: the quantities just computed are
    // scaled to the selector's count, so the plan must show that same count.
    batch.update(widget.planRef, {
      'itemIds': itemIds,
      'quantities': quantities,
      'servings': servingsForStore(servings),
    });
    await batch.commit();
    _servingsPersisted = true;
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final lang = LanguageService.instance.code.value;
    int cmp(_IngRow a, _IngRow b) {
      final c = categoryRank(a.category).compareTo(categoryRank(b.category));
      return c != 0 ? c : _rows.indexOf(a).compareTo(_rows.indexOf(b));
    }
    // Added first, then skipped; each group ordered by category.
    final ordered = [
      ..._rows.where((r) => r.added).toList()..sort(cmp),
      ..._rows.where((r) => !r.added).toList()..sort(cmp),
    ];
    final orderKey = ValueKey(ordered.map((r) => r.id).join('|'));

    return Dialog(
      insetPadding: const EdgeInsets.all(16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // ── Servings selector ───────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 8, 4),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.recipeAddToShoppingList,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                IconButton(
                  onPressed: prevServings(servings) == null
                      ? null
                      : () => setState(() {
                            servings = prevServings(servings)!;
                            _rescale();
                          }),
                  icon: const Icon(Icons.remove),
                ),
                // Pressing the count opens the portions sheet: type the
                // portions, or one ingredient's amount and the rest follow.
                InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: _openPortionsSheet,
                  onLongPress: _openPortionsSheet,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                    child: Text(formatServings(servings)),
                  ),
                ),
                IconButton(
                  onPressed: () => setState(() {
                    servings = nextServings(servings);
                    _rescale();
                  }),
                  icon: const Icon(Icons.add),
                ),
                const Padding(
                  padding: EdgeInsets.only(right: 8),
                  child: Icon(Icons.people_outline),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          // ── Ingredient list ─────────────────────────────────────
          Flexible(
            child: ListView(
              key: orderKey,
              shrinkWrap: true,
              children: ordered.map((row) {
                return IngredientRowTile(
                  key: ValueKey(row.id),
                  id: row.id,
                  name: row.name,
                  description: row.description,
                  added: row.added,
                  cur: row.cur,
                  lang: lang,
                  onToggle: () => setState(() => row.added = !row.added),
                  onDecrease: () => setState(() => row.cur = stepQuantity(row.cur, -1)),
                  onIncrease: () => setState(() {
                    // Seed a quantity for a no-amount row from the
                    // ingredient's default unit, so + works on items
                    // that were added without a quantity.
                    if (!row.cur.values.any((v) => v != null && v > 0)) {
                      row.cur = {row.unit: UnitsCache.instance.increment(row.unit)};
                    } else {
                      row.cur = stepQuantity(row.cur, 1);
                    }
                  }),
                );
              }).toList(),
            ),
          ),
          const Divider(height: 1),
          // ── Actions ─────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.all(8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: saving ? null : () => Navigator.pop(context),
                  child: Text(l10n.commonSkip),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  onPressed: saving ? null : _submit,
                  child: saving
                      ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CupertinoActivityIndicator(),
                  )
                      : Text(l10n.commonAdd),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The portions sheet: the portion count and every ingredient's amount as
/// fields. Typing in any of them scales all the others with it, so "500 g
/// pasta" sets the portions that make it 500 g. Pops the new portion count.
class _PortionsSheet extends StatefulWidget {
  const _PortionsSheet({
    required this.servings,
    required this.baseServings,
    required this.rows,
    required this.lang,
  });

  final double servings;
  final double baseServings;
  final List<({String name, Map<String, num?> base})> rows;
  final String lang;

  @override
  State<_PortionsSheet> createState() => _PortionsSheetState();
}

/// One ingredient's field: its amount for [baseServings] in the stored unit,
/// and the unit it is shown in, fixed while the sheet is open.
class _AmountField {
  _AmountField(this.name, this.baseAmount, this.unitId, this.toShown);
  final String name;
  final num baseAmount; // stored unit, at the recipe's base servings
  final String unitId; // shown unit
  final num toShown; // stored unit -> shown unit, e.g. 1000 for kg shown as g
  final controller = TextEditingController();
}

class _PortionsSheetState extends State<_PortionsSheet> {
  late double _servings = widget.servings;
  final _portions = TextEditingController();
  final _fields = <_AmountField>[];

  double get _base => widget.baseServings <= 0 ? 1 : widget.baseServings;

  @override
  void initState() {
    super.initState();
    final units = UnitsCache.instance;
    for (final row in widget.rows) {
      final entry = row.base.entries.where((e) => e.value != null && e.value! > 0).firstOrNull;
      if (entry == null) continue;
      final (_, shownId) = units.shown(entry.value! * _servings / _base, entry.key);
      final id = shownId ?? entry.key;
      final toShown = units.inSmallUnits({entry.key: 1}).values.single /
          units.inSmallUnits({id: 1}).values.single;
      _fields.add(_AmountField(row.name, entry.value!, id, toShown));
    }
    _fill();
  }

  @override
  void dispose() {
    _portions.dispose();
    for (final f in _fields) {
      f.controller.dispose();
    }
    super.dispose();
  }

  String _number(num v) {
    final r = (v * 100).round() / 100;
    final text = r == r.roundToDouble() ? r.toInt().toString() : r.toString();
    return widget.lang == 'en' ? text : text.replaceAll('.', ',');
  }



  /// Writes the current count into every field except [typing], the one the
  /// user is typing in.
  void _fill({TextEditingController? typing}) {
    if (typing != _portions) _portions.text = _number(_servings);
    for (final f in _fields) {
      if (f.controller == typing) continue;
      f.controller.text = _number(f.baseAmount * _servings / _base * f.toShown);
    }
  }

  void _portionsTyped(String text) {
    final v = parseDecimal(text);
    if (v == null || v <= 0) return;
    _servings = v.toDouble();
    _fill(typing: _portions);
  }

  void _amountTyped(_AmountField f, String text) {
    final v = parseDecimal(text);
    if (v == null || v <= 0) return;
    _servings = v / f.toShown / f.baseAmount * _base;
    _fill(typing: f.controller);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    InputDecoration box() => const InputDecoration(
          isDense: true,
          border: OutlineInputBorder(),
        );
    const keyboard = TextInputType.numberWithOptions(decimal: true);
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 4),
              child: Text(l10n.portionsTitle, style: theme.textTheme.titleMedium),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Text(l10n.portionsHint,
                  style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: Row(
                children: [
                  const Icon(Icons.people_outline),
                  const SizedBox(width: 12),
                  Expanded(child: Text(l10n.recipeServings, style: theme.textTheme.titleSmall)),
                  SizedBox(
                    width: 96,
                    child: TextField(
                      controller: _portions,
                      autofocus: true,
                      keyboardType: keyboard,
                      textAlign: TextAlign.end,
                      decoration: box(),
                      inputFormatters: [decimalInputFormatter],
                      onChanged: _portionsTyped,
                    ),
                  ),
                  const SizedBox(width: 48),
                ],
              ),
            ),
            const Divider(),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                children: [
                  for (final f in _fields)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        children: [
                          Expanded(child: Text(f.name)),
                          SizedBox(
                            width: 96,
                            child: TextField(
                              controller: f.controller,
                              keyboardType: keyboard,
                              textAlign: TextAlign.end,
                              decoration: box(),
                              inputFormatters: [decimalInputFormatter],
                              onChanged: (text) => _amountTyped(f, text),
                            ),
                          ),
                          SizedBox(
                            width: 48,
                            child: Padding(
                              padding: const EdgeInsets.only(left: 8),
                              child: Text(UnitsCache.instance.display(f.unitId, widget.lang, 2)),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
              child: FilledButton(
                onPressed: () => Navigator.pop(context, (_servings * 100).round() / 100),
                child: Text(l10n.commonDone),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
