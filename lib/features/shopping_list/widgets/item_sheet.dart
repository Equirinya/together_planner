import 'package:flutter/material.dart';

import 'package:couple_planner/core/firebase.dart';
import 'package:couple_planner/core/language.dart';
import 'package:couple_planner/core/widgets/storage_image.dart';
import 'package:couple_planner/features/ingredients/models/ingredients.dart';
import 'package:couple_planner/features/ingredients/services/units_cache.dart';
import 'package:couple_planner/features/ingredients/widgets/avatar.dart';
import 'package:couple_planner/features/ingredients/widgets/quantity_editor.dart'
    show decimalInputFormatter, parseDecimal;
import 'package:couple_planner/features/recipes/services/recipe_localization.dart';
import 'package:couple_planner/features/shopping_list/manual_contributions.dart';

/// What the item sheet hands back when it closes. A field is null when it was
/// left as it was, so only real changes are written.
typedef ShoppingItemChanges = ({
  String? name,
  String? description,
  // In g and ml, like the stored quantity. Empty means "no amount".
  Map<String, num>? amounts,
});

/// The sheet a tap on a shopping-list item opens: its name, description and
/// every amount it has, each editable, and below them where it came from.
///
/// Changes are handed to [onChanged] when the sheet closes, however it is
/// closed, the same way the quick quantity editor keeps its edits.
class ShoppingItemSheet extends StatefulWidget {
  const ShoppingItemSheet({
    super.key,
    required this.item,
    required this.groupId,
    required this.lang,
    required this.onChanged,
    required this.onOpenRecipe,
  });

  final Map<String, dynamic> item;
  final String groupId;
  final String lang;
  final Future<void> Function(ShoppingItemChanges changes) onChanged;

  /// The sheet has already closed itself when this is called.
  final void Function(String recipeId) onOpenRecipe;

  static Future<void> show(
    BuildContext context, {
    required Map<String, dynamic> item,
    required String groupId,
    required String lang,
    required Future<void> Function(ShoppingItemChanges changes) onChanged,
    required void Function(String recipeId) onOpenRecipe,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => ShoppingItemSheet(
        item: item,
        groupId: groupId,
        lang: lang,
        onChanged: onChanged,
        onOpenRecipe: onOpenRecipe,
      ),
    );
  }

  @override
  State<ShoppingItemSheet> createState() => _ShoppingItemSheetState();
}

/// One amount line: a number and its unit.
class _AmountRow {
  _AmountRow(String text, this.unitId) : ctrl = TextEditingController(text: text);

  final TextEditingController ctrl;
  String unitId;
}

class _ShoppingItemSheetState extends State<ShoppingItemSheet> {
  late final String _initialName = (widget.item['displayName'] ?? '').toString();
  late final String _initialDescription = (widget.item['description'] ?? '').toString();
  late final TextEditingController _name = TextEditingController(text: _initialName);
  late final TextEditingController _description = TextEditingController(text: _initialDescription);
  final List<_AmountRow> _rows = [];

  /// Set by any touch on the amounts. Comparing them instead would count the
  /// rounding of 4002 g to "4 kg" as a change.
  bool _amountsChanged = false;

  /// Loaded once: typing rebuilds the sheet, and must not reload the list.
  late final Future<_Sources> _sources = _loadSources(widget.groupId, widget.item, widget.lang);

  /// [q] with a decimal comma except in English, like amounts everywhere else.
  String _text(num q) => widget.lang == 'en' ? fmtQty(q) : fmtQty(q).replaceAll('.', ',');

  @override
  void initState() {
    super.initState();
    // Shown the way the list shows them: 4 kg, not the 4002 g that is stored.
    final amounts = UnitsCache.instance.readAmounts(widget.item['quantity']);
    for (final e in amounts.entries) {
      final (qty, unitId) = UnitsCache.instance.shown(e.value, e.key);
      _rows.add(_AmountRow(_text(qty), unitId ?? e.key));
    }
    // An item without an amount still gets a line, ready to type into or step up.
    if (_rows.isEmpty) _rows.add(_AmountRow('', kDefaultUnitId));
  }

  @override
  void dispose() {
    _save();
    _name.dispose();
    _description.dispose();
    for (final row in _rows) {
      row.ctrl.dispose();
    }
    super.dispose();
  }

  void _save() {
    final name = _name.text.trim();
    final description = _description.text.trim();
    Map<String, num>? amounts;
    if (_amountsChanged) {
      // Two lines in units that convert (1 kg and 200 g) become one amount.
      amounts = {};
      for (final row in _rows) {
        final qty = parseDecimal(row.ctrl.text);
        if (qty != null && qty > 0) {
          amounts = UnitsCache.instance.addAmounts(amounts, {row.unitId: qty});
        }
      }
    }
    final changes = (
      // An emptied name keeps the old one: a row with no name can't be read.
      name: name.isNotEmpty && name != _initialName ? name : null,
      description: description != _initialDescription ? description : null,
      amounts: amounts,
    );
    if (changes.name == null && changes.description == null && changes.amounts == null) return;
    widget.onChanged(changes);
  }

  void _step(_AmountRow row, int direction) {
    final qty = parseDecimal(row.ctrl.text) ?? 0;
    // The same steps as the quick editor: 950 g + 1 step is 1 kg.
    final (next, unitId) = UnitsCache.instance.step(qty, row.unitId, direction);
    setState(() {
      row.ctrl.text = _text(next);
      row.unitId = unitId ?? row.unitId;
      _amountsChanged = true;
    });
  }

  void _removeRow(_AmountRow row) {
    setState(() {
      _rows.remove(row);
      _amountsChanged = true;
    });
    // After the frame that stops drawing its field.
    WidgetsBinding.instance.addPostFrameCallback((_) => row.ctrl.dispose());
  }

  InputDecoration _fieldDecoration(BuildContext context, {String? label, String? hint}) {
    final cs = Theme.of(context).colorScheme;
    return InputDecoration(
      labelText: label,
      hintText: hint,
      // The filled style keeps the floating label inside the field, where an
      // outline would put it on the edge.
      filled: true,
      fillColor: cs.surfaceContainerHighest,
      border: const UnderlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(12)),
        borderSide: BorderSide.none,
      ),
      focusedBorder: UnderlineInputBorder(
        borderRadius: const BorderRadius.all(Radius.circular(12)),
        borderSide: BorderSide(color: cs.primary, width: 2),
      ),
    );
  }

  Widget _sectionLabel(BuildContext context, String text) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 24, 4, 8),
      child: Text(
        text,
        style: theme.textTheme.titleSmall?.copyWith(color: theme.colorScheme.primary),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ── name and description ──────────────────────────────────────
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Avatar(
                    ingredientId: (widget.item['ingredientId'] ?? kUnknownIngredient).toString(),
                    radius: 24,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TextField(
                        controller: _name,
                        textCapitalization: TextCapitalization.sentences,
                        textInputAction: TextInputAction.next,
                        style: theme.textTheme.titleMedium,
                        decoration: _fieldDecoration(context, label: l10n.shoppingItemName),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _description,
                        textCapitalization: TextCapitalization.sentences,
                        textInputAction: TextInputAction.done,
                        decoration: _fieldDecoration(context, label: l10n.shoppingItemDescription),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            // ── amounts ───────────────────────────────────────────────────
            _sectionLabel(context, l10n.shoppingItemAmount),
            for (final row in _rows)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: _amountRow(context, row),
              ),

            // ── where it came from ────────────────────────────────────────
            _sectionLabel(context, l10n.shoppingSourcesTitle),
            Material(
              type: MaterialType.transparency,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(color: cs.outlineVariant),
              ),
              clipBehavior: Clip.antiAlias,
              // Loading takes the room of one source, so a single one lands
              // without a jump; more than one grow the box smoothly.
              child: AnimatedSize(
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeOut,
                alignment: Alignment.topCenter,
                child: _sourcesList(context),
              ),
            ),

            const SizedBox(height: 24),
            FilledButton(
              onPressed: () => Navigator.of(context).maybePop(),
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
              child: Text(l10n.commonDone),
            ),
          ],
        ),
      ),
    );
  }

  Widget _amountRow(BuildContext context, _AmountRow row) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final units = UnitsCache.instance.forPicker(widget.lang);
    final qty = parseDecimal(row.ctrl.text) ?? 0;
    DropdownMenuItem<String> unitItem(UnitModel u) => DropdownMenuItem(
          value: u.id,
          child: Text(u.display(widget.lang, qty), overflow: TextOverflow.ellipsis),
        );

    return Row(
      children: [
        Expanded(
          flex: 2,
          child: TextField(
            controller: row.ctrl,
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [decimalInputFormatter],
            decoration: _fieldDecoration(context, hint: '0').copyWith(
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 14),
            ),
            onChanged: (_) => setState(() => _amountsChanged = true),
          ),
        ),
        const SizedBox(width: 6),
        Expanded(
          flex: 3,
          child: Container(
            height: 48,
            padding: const EdgeInsets.only(left: 12, right: 4),
            decoration: BoxDecoration(
              color: cs.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(12),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                isExpanded: true,
                borderRadius: BorderRadius.circular(12),
                value: UnitsCache.instance.byId(row.unitId) != null ? row.unitId : null,
                // The everyday units first, the rest alphabetically below a line.
                items: [
                  for (final u in units.common) unitItem(u),
                  if (units.common.isNotEmpty && units.other.isNotEmpty)
                    const DropdownMenuItem(enabled: false, value: '', child: Divider()),
                  for (final u in units.other) unitItem(u),
                ],
                onChanged: (v) {
                  if (v == null || v.isEmpty) return;
                  setState(() {
                    row.unitId = v;
                    _amountsChanged = true;
                  });
                },
              ),
            ),
          ),
        ),
        const SizedBox(width: 6),
        // Both steppers on the right, side by side, like a stepper control.
        IconButton.filledTonal(
          onPressed: () => _step(row, -1),
          icon: const Icon(Icons.remove),
        ),
        IconButton.filledTonal(
          onPressed: () => _step(row, 1),
          icon: const Icon(Icons.add),
        ),
        // A single line is emptied rather than removed, so there is always
        // one to type into.
        if (_rows.length > 1)
          IconButton(
            onPressed: () => _removeRow(row),
            tooltip: l10n.commonRemove,
            icon: Icon(Icons.close, color: cs.onSurfaceVariant),
          ),
      ],
    );
  }

  Widget _sourcesList(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    Widget amount(Map<String, num> q) => Text(_amountLabel(q, widget.lang), style: textTheme.labelLarge);

    return FutureBuilder<_Sources>(
      future: _sources,
      builder: (context, snap) {
        // Both shaped like a source row (same 44 px leading), so they are
        // exactly as tall as one.
        if (!snap.hasData) {
          return const ListTile(
            leading: SizedBox.square(
              dimension: 44,
              child: Center(
                child: SizedBox.square(dimension: 22, child: CircularProgressIndicator(strokeWidth: 2.5)),
              ),
            ),
            title: Text(''),
          );
        }
        final (recipes, manual) = snap.data!;
        if (recipes.isEmpty && manual.isEmpty) {
          return ListTile(
            leading: SizedBox.square(
              dimension: 44,
              child: Icon(Icons.info_outline, color: cs.onSurfaceVariant),
            ),
            title: Text(l10n.shoppingSourcesNone),
          );
        }
        final me = auth.currentUser?.uid;
        return Column(
          children: [
            for (final s in recipes)
              ListTile(
                leading: ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: SizedBox.square(
                    dimension: 44,
                    child: s.image == null
                        ? ColoredBox(
                            color: cs.secondaryContainer,
                            child: Icon(Icons.restaurant_menu, color: cs.onSecondaryContainer),
                          )
                        : StorageImage(storagePath: s.image!, fit: BoxFit.cover, memCacheWidth: 96),
                  ),
                ),
                title: Text(s.name, maxLines: 2, overflow: TextOverflow.ellipsis),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (s.quantity.isNotEmpty) amount(s.quantity),
                    const SizedBox(width: 4),
                    Icon(Icons.chevron_right, color: cs.onSurfaceVariant),
                  ],
                ),
                onTap: () {
                  Navigator.of(context).pop();
                  widget.onOpenRecipe(s.recipeId);
                },
              ),
            // Whatever wasn't put there by a cooking plan: the amounts members
            // added (or edited in) by hand.
            for (final m in manual)
              ListTile(
                leading: SizedBox.square(
                  dimension: 44,
                  child: CircleAvatar(
                    backgroundColor: cs.tertiaryContainer,
                    child: Icon(Icons.person_outline, color: cs.onTertiaryContainer),
                  ),
                ),
                title: Text(m.uid == me
                    ? (recipes.isEmpty ? l10n.shoppingAddedByYou : l10n.shoppingRestAddedByYou)
                    : (recipes.isEmpty ? l10n.shoppingAddedBy(m.name) : l10n.shoppingRestAddedBy(m.name))),
                // Spaced like the recipe rows' chevron, so the amounts line up.
                trailing: m.quantity.isEmpty
                    ? null
                    : Padding(padding: const EdgeInsets.only(right: 28), child: amount(m.quantity)),
              ),
          ],
        );
      },
    );
  }
}

// =============================================================================
// Where the item came from
// =============================================================================

/// A single recipe that contributed this shopping-list item, with the summed
/// amount it added (across all its cooking plans).
class _RecipeSource {
  _RecipeSource({required this.recipeId, required this.name, required this.image, required this.quantity});

  final String recipeId;
  final String name;
  final String? image;
  final Map<String, num> quantity;
}

/// A group member who put part of this item on the list by hand, with the
/// amount they contributed (empty when they added it without a quantity).
class _ManualSource {
  _ManualSource({required this.uid, required this.name, required this.quantity});

  final String uid;
  final String name;
  final Map<String, num> quantity;
}

typedef _Sources = (List<_RecipeSource>, List<_ManualSource>);

String _amountLabel(Map<String, num> q, String lang) => UnitsCache.instance
    .readAmounts(q)
    .entries
    .map((e) => UnitsCache.instance.format(e.value, e.key, lang))
    .join(' + ');

Future<_Sources> _loadSources(String groupId, Map<String, dynamic> item, String lang) async {
  final recipes = _loadRecipeSources(groupId, item['id'] as String, lang);
  final manual = _loadManualSources(readManualQuantities(item[kManualQuantitiesField]));
  return (await recipes, await manual);
}

/// The recipes whose cooking plans put this item on the list, with the
/// amounts summed per recipe.
Future<List<_RecipeSource>> _loadRecipeSources(String groupId, String itemId, String lang) async {
  final group = firestore.collection('groups').doc(groupId);
  final plansSnap = await group.collection('cooking_plan').where('itemIds', arrayContains: itemId).get();

  final byRecipe = <String, Map<String, num>>{};
  for (final plan in plansSnap.docs) {
    final data = plan.data();
    final recipeId = (data['recipe'] ?? '').toString();
    if (recipeId.isEmpty) continue;
    final itemIds = List<String>.from(data['itemIds'] ?? const []);
    final quantities = List<dynamic>.from(data['quantities'] ?? const []);
    final idx = itemIds.indexOf(itemId);
    final agg = byRecipe.putIfAbsent(recipeId, () => <String, num>{});
    if (idx >= 0 && idx < quantities.length && quantities[idx] is Map) {
      (quantities[idx] as Map).forEach((k, v) {
        if (v is num) agg[k.toString()] = (agg[k.toString()] ?? 0) + v;
      });
    }
  }

  final sources = <_RecipeSource>[];
  await Future.wait(byRecipe.entries.map((e) async {
    final snap = await group.collection('recipes').doc(e.key).get();
    if (!snap.exists) return;
    // The doc stores an English base plus a `translations` map, so swap in the
    // user's language before showing the title (see localizeRecipeData).
    final rd = localizeRecipeData(snap.data()!, lang);
    final imgs = List<String>.from(rd['images'] ?? const []);
    sources.add(_RecipeSource(
      recipeId: e.key,
      name: (rd['name'] ?? 'Unnamed Recipe').toString(),
      image: imgs.isNotEmpty ? imgs.first : null,
      quantity: e.value,
    ));
  }));
  return sources;
}

/// The members who added part of the item by hand, by their public username.
/// The signed-in user is shown as "You" without a lookup.
Future<List<_ManualSource>> _loadManualSources(Map<String, Map<String, num>> manual) {
  final me = auth.currentUser?.uid;
  return Future.wait(manual.entries.map((e) async {
    if (e.key == me) return _ManualSource(uid: e.key, name: l10n.moneyYou, quantity: e.value);
    var name = l10n.groupRoleMember;
    try {
      final snap = await firestore.collection('users_public').doc(e.key).get();
      final username = snap.data()?['username']?.toString();
      if (username != null && username.isNotEmpty) name = username;
    } catch (_) {}
    return _ManualSource(uid: e.key, name: name, quantity: e.value);
  }));
}
