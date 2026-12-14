import 'dart:async';

import 'package:couple_planner/features/shopping_list/manual_contributions.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';

import 'package:couple_planner/features/ingredients/services/units_cache.dart';
import 'package:couple_planner/core/language.dart';
import 'package:couple_planner/features/recipes/services/adopt_public_recipe.dart';
import 'package:couple_planner/features/recipes/services/recipe_localization.dart';
import 'package:couple_planner/core/firebase.dart';
import 'package:couple_planner/features/recipes/servings.dart';
import 'package:couple_planner/features/recipes/widgets/add_to_shopping_list_dialog.dart'
    show AddToShoppingListDialogState, IngPreload, isSameListItem;

/// Where a meal-plan day's recipe comes from.
enum MealPlanSource { own, public, newIdea }

MealPlanSource _sourceFromString(String s) {
  switch (s) {
    case 'own':
      return MealPlanSource.own;
    case 'public':
      return MealPlanSource.public;
    default:
      return MealPlanSource.newIdea;
  }
}

String _sourceToString(MealPlanSource s) {
  switch (s) {
    case MealPlanSource.own:
      return 'own';
    case MealPlanSource.public:
      return 'public';
    case MealPlanSource.newIdea:
      return 'new';
  }
}

String _dateKey(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

final _functions = FirebaseFunctions.instanceFor(region: 'europe-west1');

/// One proposed (or already-committed) day in a generated meal plan.
class MealPlanSlot {
  /// Mutable only so the "Additionally?" extra can be re-planted on the plan's
  /// middle day once the day slots are known (see [isExtra]); day slots keep
  /// the date they were generated for.
  DateTime date;
  MealPlanSource source;
  String? recipeId; // set for `own`; also set for `newIdea` once generation starts
  String? publicRecipeId;
  String? publicImage;
  String name;
  String? description;
  String reason;
  List<String> dietary;

  /// Client-only: excluded from the batch when true, kept around (not
  /// deleted) so the overview can offer an undo before confirm.
  bool removed = false;

  /// Client-only: true while a swap for this single day is in flight.
  bool regenerating = false;

  /// Client-only: true for the optional "Additionally?" suggestion — a
  /// complementary non-main item (soup, dessert, side, …) shown once at the end
  /// of the proposal, separated from the days. It is planned onto one of the
  /// plan's middle days (see [date]) alongside that day's main and committed
  /// with the rest, unless the user disables it via [removed].
  bool isExtra = false;

  MealPlanSlot({
    required this.date,
    required this.source,
    this.recipeId,
    this.publicRecipeId,
    this.publicImage,
    required this.name,
    this.description,
    required this.reason,
    this.dietary = const [],
  });

  factory MealPlanSlot.fromJson(DateTime date, Map<String, dynamic> json) {
    final rawDescription = (json['description'] as String?)?.trim();
    return MealPlanSlot(
      date: date,
      source: _sourceFromString((json['source'] ?? '').toString()),
      recipeId: json['recipeId'] as String?,
      publicRecipeId: json['publicRecipeId'] as String?,
      publicImage: json['image'] as String?,
      name: (json['name'] ?? '').toString(),
      description: (rawDescription != null && rawDescription.isNotEmpty) ? rawDescription : null,
      reason: (json['reason'] ?? '').toString(),
      dietary: List<String>.from(json['dietary'] ?? const []),
    );
  }
}

/// A day already written to Firestore (recipe + cooking_plan created).
class MealPlanCommittedSlot {
  final DateTime date;
  final String recipeId;
  final DocumentReference<Map<String, dynamic>> planRef;
  const MealPlanCommittedSlot(this.date, this.recipeId, this.planRef);
}

/// The outcome of a [generateMealPlan] call: the per-day [slots] plus an
/// optional [extra] — the complementary "Additionally?" non-main suggestion,
/// present only when [generateMealPlan] was asked for one via `includeExtra`
/// or `extraOnly`.
class MealPlanGenResult {
  final List<MealPlanSlot> slots;
  final MealPlanSlot? extra;
  const MealPlanGenResult(this.slots, this.extra);
}

/// Calls `recipes-generateMealPlan`. Reused for the initial proposal, a
/// single-day swap and a full regenerate — callers just vary
/// [regenerateDates]/[lockedSlots]/[avoidNames]. The server re-derives which
/// dates are actually empty, so the returned slots may cover fewer dates than
/// requested (e.g. another group member filled one in the meantime).
///
/// Set [includeExtra] to also request the complementary "Additionally?"
/// suggestion, or [extraOnly] to regenerate just that extra without touching
/// any day slots (the returned [MealPlanGenResult.slots] is then empty).
Future<MealPlanGenResult> generateMealPlan({
  required String groupId,
  required DateTime startDate,
  required int days,
  required int people,
  required List<String> dietary,
  required List<String> styles,
  String notes = '',
  required List<DateTime> regenerateDates,
  List<MealPlanSlot> lockedSlots = const [],
  List<String> avoidNames = const [],
  bool includeExtra = false,
  bool extraOnly = false,
  required String lang,
}) async {
  final res = await _functions.httpsCallable('recipes-generateMealPlan').call(<String, dynamic>{
    'groupId': groupId,
    'startDate': _dateKey(startDate),
    'days': days,
    'people': people,
    'dietary': dietary,
    'styles': styles,
    'notes': notes,
    'regenerateDates': regenerateDates.map(_dateKey).toList(),
    'lockedSlots': [
      for (final s in lockedSlots) {'source': _sourceToString(s.source), 'name': s.name},
    ],
    'avoidNames': avoidNames,
    'includeExtra': includeExtra,
    'extraOnly': extraOnly,
    'lang': lang,
  });
  final data = Map<String, dynamic>.from(res.data as Map);
  final rawSlots = List<dynamic>.from(data['slots'] ?? const []);
  final dates = List<String>.from(data['generatedDates'] ?? const []);

  final slots = <MealPlanSlot>[];
  for (int i = 0; i < dates.length && i < rawSlots.length; i++) {
    final parts = dates[i].split('-').map(int.parse).toList();
    final date = DateTime(parts[0], parts[1], parts[2]);
    slots.add(MealPlanSlot.fromJson(date, Map<String, dynamic>.from(rawSlots[i] as Map)));
  }

  MealPlanSlot? extra;
  final rawExtra = data['extra'];
  if (rawExtra is Map) {
    // The server picks no day for the extra; [startDate] is a placeholder the
    // caller replaces with the plan's middle day before showing/committing it.
    extra = MealPlanSlot.fromJson(startDate, Map<String, dynamic>.from(rawExtra))..isExtra = true;
  }
  return MealPlanGenResult(slots, extra);
}

/// Fires the staged public-recipe-generation callable for a brand-new idea,
/// writing directly into `public_recipes` rather than a group's own recipes —
/// so a proposal the user never confirms leaves nothing behind in any group,
/// just a new entry in the shared public pool (see
/// `recipes-generatePublicRecipeStaged`). Returns the new public recipe id
/// immediately — the id is generated client-side and the call is
/// fire-and-forget, matching how RecipePage does this for suggestion
/// taps/drags. Generation continues in the background; await
/// [_awaitIngredientsReady] before the recipe's ingredients are needed, and
/// adopt it into the group (see [commitMealPlan]) once the plan is confirmed.
String startNewIdeaGeneration({
  required String name,
  required int servings,
  required String lang,
}) {
  final ref = firestore.collection('public_recipes').doc();
  _functions.httpsCallable('recipes-generatePublicRecipeStaged').call(<String, dynamic>{
    'recipeId': ref.id,
    'prompt': name,
    'lang': lang,
    'targetServings': servings,
  }).ignore();
  return ref.id;
}

/// Waits until [recipeRef]'s ingredients have finished generating, resolving
/// immediately if they already have (or were never staged, e.g. own/public
/// recipes). Mirrors RecipePage's `_awaitIngredientsStage`.
Future<void> _awaitIngredientsReady(DocumentReference<Map<String, dynamic>> recipeRef) async {
  final snap = await recipeRef.get();
  final pending = List<String>.from(snap.data()?['pending'] ?? const []);
  if (!pending.contains('ingredients')) return;

  final ready = Completer<void>();
  late final StreamSubscription<DocumentSnapshot<Map<String, dynamic>>> sub;
  sub = recipeRef.snapshots().listen((snap) {
    final data = snap.data();
    if (data == null || ready.isCompleted) return;
    if (data['generationError'] == true) {
      ready.completeError(Exception('Recipe generation failed'));
      return;
    }
    if (!data.containsKey('pending')) return;
    final p = List<String>.from(data['pending'] ?? const []);
    if (!p.contains('ingredients')) ready.complete();
  }, onError: (Object e) {
    if (!ready.isCompleted) ready.completeError(e);
  });
  try {
    await ready.future;
  } finally {
    sub.cancel();
  }
}

/// Writes every (non-removed) slot to Firestore: an existing own recipe just
/// gets a new cooking_plan doc; a public recipe is adopted (reusing
/// [adoptPublicRecipeFromPreload] verbatim) and then planned; a new idea's
/// public recipe generation already started from an earlier
/// [startNewIdeaGeneration] call (fired as soon as the overview showed the
/// proposal) — this waits for its ingredients if they aren't ready yet, then
/// adopts it into the group exactly like a public recipe (it lived only in
/// `public_recipes` until now) and plans it. Every created plan's `servings`
/// is [people], regardless of the recipe's own stored default.
Future<List<MealPlanCommittedSlot>> commitMealPlan({
  required DocumentReference<Map<String, dynamic>> group,
  required String uid,
  required String lang,
  required int people,
  required List<MealPlanSlot> slots,
  Map<String, Future<PublicRecipePreload>>? publicPreloads,
}) async {
  return Future.wait(slots.map((slot) async {
    final ts =
        Timestamp.fromDate(DateTime(slot.date.year, slot.date.month, slot.date.day, 12));
    String recipeId;
    switch (slot.source) {
      case MealPlanSource.own:
        recipeId = slot.recipeId!;
        break;
      case MealPlanSource.public:
        final preloadFuture =
            publicPreloads?[slot.publicRecipeId] ?? preloadPublicRecipe(slot.publicRecipeId!);
        final preload = await preloadFuture;
        final result = await adoptPublicRecipeFromPreload(
          groupId: group.id,
          publicRecipeId: slot.publicRecipeId!,
          preload: preload,
          uid: uid,
          lang: lang,
        );
        result.imageUpload.ignore();
        recipeId = result.recipeId;
        break;
      case MealPlanSource.newIdea:
        final publicRecipeId = slot.recipeId ??
            startNewIdeaGeneration(name: slot.name, servings: people, lang: lang);
        await _awaitIngredientsReady(
            firestore.collection('public_recipes').doc(publicRecipeId));
        final ideaPreloadFuture =
            publicPreloads?[publicRecipeId] ?? preloadPublicRecipe(publicRecipeId);
        final ideaPreload = await ideaPreloadFuture;
        final ideaResult = await adoptPublicRecipeFromPreload(
          groupId: group.id,
          publicRecipeId: publicRecipeId,
          preload: ideaPreload,
          uid: uid,
          lang: lang,
        );
        ideaResult.imageUpload.ignore();
        recipeId = ideaResult.recipeId;
        break;
    }
    final planRef = group.collection('cooking_plan').doc();
    await planRef.set({'recipe': recipeId, 'plannedFor': ts, 'servings': people});
    return MealPlanCommittedSlot(slot.date, recipeId, planRef);
  }));
}

/// One ingredient row in the multi-recipe shopping-list review, scaled to the
/// section's current [MealPlanRecipeSection.servings].
class MealPlanIngredientRow {
  final String id; // ingredientId
  final String name;
  final String description;
  final String category;
  final String unit;
  final Map<String, num?> base; // amounts at the recipe's own base servings
  Map<String, num?> cur; // amounts scaled to the section's current servings
  bool added;

  MealPlanIngredientRow({
    required this.id,
    required this.name,
    required this.description,
    required this.category,
    required this.unit,
    required this.base,
    required this.added,
  }) : cur = Map.of(base);
}

/// One committed day's ingredient rows in the shopping-list review page.
class MealPlanRecipeSection {
  final DateTime date;
  final String recipeId;
  final String recipeName;
  final List<String> images;
  final DocumentReference<Map<String, dynamic>> planRef;
  // Servings the recipe's own ingredient quantities correspond to. A double
  // because a recipe's base can be fractional (e.g. 0.5) — flooring it to an
  // int before scaling would silently double every quantity.
  final double baseServings;
  int servings;
  final List<MealPlanIngredientRow> rows;

  MealPlanRecipeSection({
    required this.date,
    required this.recipeId,
    required this.recipeName,
    required this.images,
    required this.planRef,
    required this.baseServings,
    required this.servings,
    required this.rows,
  });

  /// Rescales every row's [MealPlanIngredientRow.cur] from [baseServings] to
  /// [servings].
  void rescale() {
    for (final row in rows) {
      row.cur = scaleQuantity(row.base, baseServings, servings.toDouble());
    }
  }
}

/// Loads one [MealPlanRecipeSection] per committed slot in parallel, reusing
/// the existing, unchanged [AddToShoppingListDialogState.loadRows]. Each
/// section starts scaled to [people] (the batch's requested serving count),
/// not the recipe's own stored default.
Future<List<MealPlanRecipeSection>> loadShoppingSections({
  required DocumentReference<Map<String, dynamic>> group,
  required List<MealPlanCommittedSlot> committed,
  required int people,
}) {
  return Future.wait(committed.map((c) async {
    final recipeRef = group.collection('recipes').doc(c.recipeId);
    final recipeFuture = recipeRef.get();
    final rowsFuture = AddToShoppingListDialogState.loadRows(group, c.recipeId);
    final recipeSnap = await recipeFuture;
    final List<IngPreload> preload = await rowsFuture;

    final data = localizeRecipeData(
        recipeSnap.data() ?? {}, LanguageService.instance.code.value);
    final section = MealPlanRecipeSection(
      date: c.date,
      recipeId: c.recipeId,
      recipeName: (data['name'] ?? '').toString(),
      images: List<String>.from(data['images'] ?? const []),
      planRef: c.planRef,
      baseServings: amountsServingsOf(data),
      servings: people,
      rows: [
        for (final p in preload)
          MealPlanIngredientRow(
            id: p.id,
            name: p.name,
            description: p.description,
            category: p.category,
            unit: p.unit,
            base: p.base,
            added: p.added,
          ),
      ],
    );
    section.rescale();
    return section;
  }));
}

/// Merges ingredient contributions from every entry in [sections] into the
/// group's shopping list and records each plan's own contribution on its
/// cooking_plan doc. Rows across recipes that are the same item (same
/// ingredient, name and note, the rule the single-recipe dialog uses too) are
/// summed into a single shared shopping-list doc, while each plan's own
/// `itemIds`/`quantities` still reflects only what THAT recipe contributed —
/// so a later single-plan removal (RecipePage._removePlan) subtracts the
/// right amount rather than the merged total.
///
/// Each plan's `servings` is rewritten from its section too: [commitMealPlan]
/// wrote the serving count the flow was started with, but the review page lets
/// the user change it, and the cooking plan must show the same count the
/// quantities were scaled to.
Future<void> applyIngredientContributions({
  required DocumentReference<Map<String, dynamic>> group,
  required List<MealPlanRecipeSection> sections,
}) async {
  // One item per ingredient, name and note: "Dosentomaten" and "Tomaten"
  // share an ingredient but are different things to buy.
  // The name in the key is lowercased, matching the list's own rule
  // ([isSameListItem]): "flour" from one recipe and "Flour" from another are
  // one item, and must be summed before it is written, not written twice.
  final totals = <(String, String, String), Map<String, num>>{};
  final categories = <(String, String, String), String>{};
  final names = <(String, String, String), String>{};
  final perSectionRows = <List<((String, String, String) key, Map<String, num> q)>>[];

  for (final section in sections) {
    final rows = <((String, String, String), Map<String, num>)>[];
    for (final row in section.rows.where((r) => r.added)) {
      final key = (row.id, row.name.toLowerCase(), row.description);
      names.putIfAbsent(key, () => row.name);
      final raw = <String, num>{};
      row.cur.forEach((k, v) {
        if (v != null && v > 0) raw[k] = v;
      });
      // In g and ml, so amounts from different recipes add up in one unit.
      final q = UnitsCache.instance.inSmallUnits(raw);
      rows.add((key, q));
      final total = totals.putIfAbsent(key, () => <String, num>{});
      q.forEach((k, v) => total[k] = (total[k] ?? 0) + v);
      categories.putIfAbsent(key, () => row.category);
    }
    perSectionRows.add(rows);
  }

  final keys = totals.keys.toList();
  final existing = await Future.wait([
    for (final key in keys) group.collection('shopping_list').where('ingredientId', isEqualTo: key.$1).get(),
  ]);

  final batch = firestore.batch();
  final itemRefFor = <(String, String, String), DocumentReference<Map<String, dynamic>>>{};
  for (int i = 0; i < keys.length; i++) {
    final key = keys[i];
    final (id, _, description) = key;
    final name = names[key]!;
    final total = totals[key]!;
    final active = existing[i].docs.where((d) => isSameListItem(d.data(), name, description)).toList();
    final DocumentReference<Map<String, dynamic>> itemRef;
    if (active.isNotEmpty) {
      itemRef = active.first.reference;
      final sum = UnitsCache.instance.addAmounts(active.first['quantity'], total);
      batch.update(itemRef, {'quantity': sum.isEmpty ? null : sum});
    } else {
      itemRef = group.collection('shopping_list').doc();
      batch.set(itemRef, {
        'ingredientId': id,
        'displayName': name,
        'description': description,
        'createdAt': FieldValue.serverTimestamp(),
        'quantity': total.isEmpty ? null : total,
        'doneAt': null,
        'category': categories[key],
      });
    }
    itemRefFor[key] = itemRef;
  }

  for (int i = 0; i < sections.length; i++) {
    final itemIds = <String>[];
    final quantities = <Map<String, num>>[];
    for (final row in perSectionRows[i]) {
      itemIds.add(itemRefFor[row.$1]!.id);
      quantities.add(row.$2);
    }
    batch.update(sections[i].planRef, {
      'itemIds': itemIds,
      'quantities': quantities,
      'servings': sections[i].servings,
    });
  }
  await batch.commit();
}

/// Writes just the review page's current serving count back to every plan,
/// for the path where the user changes servings but skips the shopping list —
/// [applyIngredientContributions] never runs, so without this the plans would
/// keep the count the flow was started with.
Future<void> saveSectionServings(List<MealPlanRecipeSection> sections) async {
  if (sections.isEmpty) return;
  final batch = firestore.batch();
  for (final section in sections) {
    batch.update(section.planRef, {'servings': section.servings});
  }
  await batch.commit();
}

/// Deletes the cooking plan [planRef] and takes what it put on the shopping
/// list back off. An item left with nothing is deleted, unless someone added
/// it by hand or another plan still needs it; then it stays without an amount.
/// Ticked-off items are left alone.
Future<void> removeCookingPlan(
  DocumentReference<Map<String, dynamic>> group,
  DocumentReference<Map<String, dynamic>> planRef,
) async {
    // The plan now stores the shopping-list item ids it contributed to and the
    // matching quantities as parallel arrays, instead of an added_ingredients
    // subcollection.
    final planSnap = await planRef.get();
    final planData = planSnap.data() ?? {};
    final itemIds = List<String>.from(planData['itemIds'] ?? const []);
    final quantities = (planData['quantities'] as List?) ?? const [];
    // Read all affected shopping-list items in parallel, and for each the
    // other plans that still put something on it, then apply every change
    // (and the plan deletion) as a single atomic batch commit.
    final snaps = await Future.wait([
      for (final id in itemIds) group.collection('shopping_list').doc(id).get(),
    ]);
    final otherPlans = await Future.wait([
      for (final id in itemIds)
        group.collection('cooking_plan').where('itemIds', arrayContains: id).get(),
    ]);
    final batch = firestore.batch();
    for (int i = 0; i < snaps.length; i++) {
      final itemSnap = snaps[i];
      final item = itemSnap.data();
      // Already ticked off: it was bought, and stays in the history as it was.
      if (item == null || item['doneAt'] != null) continue;
      final q = i < quantities.length ? quantities[i] : null;
      // In g and ml on both sides, so 500 g comes off an item kept in kg too.
      final left = UnitsCache.instance.subtractAmounts(item['quantity'], q);
      if (left.isNotEmpty) {
        batch.update(itemSnap.reference, {'quantity': left});
        continue;
      }
      // Nothing left from this plan. The item still stays (without an
      // amount) when someone added it by hand or another plan still needs it.
      final addedByHand = readManualQuantities(item[kManualQuantitiesField]).isNotEmpty;
      final neededElsewhere = otherPlans[i].docs.any((d) => d.id != planRef.id);
      if (addedByHand || neededElsewhere) {
        batch.update(itemSnap.reference, {'quantity': null});
      } else {
        batch.delete(itemSnap.reference);
      }
    }
    batch.delete(planRef);
    await batch.commit();
}
