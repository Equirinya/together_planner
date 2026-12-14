// The single place an ingredient item is written to a list.
//
// Both entry points that can put something on a list go through
// [addSuggestionToList]: the search sheet when a suggestion is tapped, and the
// Siri / Shortcuts path in features/shopping_list/services/add_item_by_name.dart.
// They differ only in how they arrive at a [Suggestion] — a tap already has
// one, voice input has to parse and match its way to it — so everything from
// that point on (the merge rule, the document shape, the contribution
// attribution, the after-write ingredient resolution) lives here rather than
// being restated per caller.
//
// Deliberately free of widget imports: the callers include an intent handler
// that runs with no widget tree and no BuildContext to show anything on.
// Failures come back as [AddItemOutcome.failed] for the caller to present, and
// are logged here so the reason isn't lost on the way.

import 'package:flutter/foundation.dart';

import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:couple_planner/features/ingredients/models/ingredients.dart';
import 'package:couple_planner/features/ingredients/services/ingredient_index.dart';
import 'package:couple_planner/features/ingredients/services/units_cache.dart';
import 'package:couple_planner/features/shopping_list/manual_contributions.dart';

/// Finds the active list item that adding [s] should merge into, or null when
/// it should create a fresh item. An item matches when it shares the
/// suggestion's display name (ignoring case) and description, so differently
/// named or described entries for the same ingredient stay distinct. Units
/// don't matter: 500 g joins 4 kg as 4,5 kg, and 200 g joins 2 pcs as
/// "2 pcs + 200 g", one row either way.
Map<String, dynamic>? combineTarget(
    Suggestion s, List<Map<String, dynamic>> currentItems) {
  if (s.isRestoreDone) return null;
  for (final data in currentItems) {
    if (data['doneAt'] != null) continue;
    if ((data['displayName'] ?? '').toString().toLowerCase() !=
        s.displayName.toLowerCase()) {
      continue;
    }
    if ((data['description'] ?? '').toString() != s.description) continue;
    return data;
  }
  return null;
}

/// What adding [s] to the existing item [target] adds, in g and ml: the stated
/// amount, or for a bare add ("Mehl" again) one +/– step of what the item
/// holds (500 g gets 50 g more, 2 pcs one more). Shown on the suggestion as
/// "+50 g" and recorded as the adder's share.
Map<String, num> addedAmount(Suggestion s, Map<String, dynamic> target) {
  final units = UnitsCache.instance;
  if (s.quantity != null) return units.readAmounts(s.quantityMap);
  final existing = units.readAmounts(target['quantity']);
  if (existing.isEmpty) return {kDefaultUnitId: 1};
  final first = existing.entries.first;
  final (next, id) = units.step(first.value, first.key, 1);
  return units.subtractAmounts({id ?? first.key: next}, {first.key: first.value});
}

/// The amount [target] holds after adding [s] (see [addedAmount]).
Map<String, num> combinedAmount(Suggestion s, Map<String, dynamic> target) {
  final units = UnitsCache.instance;
  final existing = units.readAmounts(target['quantity']);
  // An item without an amount counts as one, so one more makes two.
  if (existing.isEmpty && s.quantity == null) return {kDefaultUnitId: 2};
  return units.addAmounts(existing, addedAmount(s, target));
}

/// What [addSuggestionToList] did, so a caller can phrase a confirmation
/// ("Added milk" vs "Milk is already on the list, now 3").
enum AddItemOutcome {
  /// A new item document was created.
  added,

  /// An existing active item with the same name/unit had its amount raised.
  combined,

  /// Nothing was written — empty name, or the write threw.
  failed,
}

class AddItemResult {
  const AddItemResult(this.outcome, {this.displayName = '', this.itemId});

  final AddItemOutcome outcome;

  /// The name as it now reads on the list, for use in a confirmation.
  final String displayName;

  /// The item document, absent only when [outcome] is [AddItemOutcome.failed].
  final String? itemId;

  bool get ok => outcome != AddItemOutcome.failed;
}

/// Adds [s] to [listRef], merging into an existing item where [combineTarget]
/// says it should.
///
/// [currentItems] is the caller's view of the list's active items, each a
/// document map carrying its own `id`. It is passed in rather than read here
/// because the search sheet already holds a live snapshot and must resolve the
/// merge against exactly what the user was looking at when they tapped —
/// re-reading would both cost a round-trip and risk merging into an item that
/// appeared in between. Callers with no such view (the intent handler) read it
/// themselves first.
///
/// [trackContributions] mirrors `IngredientSearchSheet.trackContributions`:
/// the shopping list records who added what, recipe ingredient lists don't.
///
/// [resolveInBackground] controls whether the post-write ingredient resolution
/// is awaited. The sheet wants it detached so the field is usable immediately;
/// an intent handler must await it, because the isolate can be torn down the
/// moment it returns and would strand the future.
///
/// Never throws — a Firestore failure comes back as [AddItemOutcome.failed].
Future<AddItemResult> addSuggestionToList(
  Suggestion s, {
  required CollectionReference<Map<String, dynamic>> listRef,
  required String lang,
  required List<Map<String, dynamic>> currentItems,
  bool trackContributions = false,
  bool resolveInBackground = true,
}) async {
  if (s.displayName.trim().isEmpty) {
    return const AddItemResult(AddItemOutcome.failed);
  }

  final target = combineTarget(s, currentItems);
  if (target != null) {
    final added = addedAmount(s, target);
    final combined = combinedAmount(s, target);

    try {
      await listRef.doc(target['id'] as String).update({
        'quantity': combined,
        // Only the amount this add contributed is attributed — whatever was
        // already on the item keeps its existing owner (a plan, or the other
        // partner).
        if (trackContributions)
          for (final e in added.entries) ...manualDelta(e.key, e.value),
      });
      return AddItemResult(
        AddItemOutcome.combined,
        displayName: (target['displayName'] ?? s.displayName).toString(),
        itemId: target['id'] as String,
      );
    } catch (e) {
      // Deliberately *not* falling through to creating a new document: a failed
      // merge that silently became a second identical row would be worse than
      // the caller reporting that nothing happened.
      debugPrint('Combining "${s.displayName}" into an existing item failed: $e');
      return const AddItemResult(AddItemOutcome.failed);
    }
  }

  // In g and ml like every other amount on a list: "1 kg" is stored as 1000 g.
  final amount = s.quantity == null
      ? null
      : UnitsCache.instance.readAmounts(s.quantityMap).entries.firstOrNull;
  try {
    final ref = await listRef.add({
      'ingredientId': s.ingredientId,
      'displayName': s.displayName,
      'description': s.description,
      'doneAt': null,
      'createdAt': FieldValue.serverTimestamp(),
      'quantity': amount == null ? null : {amount.key: amount.value.toDouble()},
      'category': s.category,
      if (trackContributions)
        if (manualQuantitiesSeed(amount?.key, amount?.value) case final seed?)
          kManualQuantitiesField: seed,
    });

    final resolution = _resolveAfterUse(ref, s, lang);
    if (!resolveInBackground) await resolution;

    return AddItemResult(
      AddItemOutcome.added,
      displayName: s.displayName,
      itemId: ref.id,
    );
  } catch (e) {
    debugPrint('Adding "${s.displayName}" to the list failed: $e');
    return const AddItemResult(AddItemOutcome.failed);
  }
}

/// After an item was written: resolve a pending ingredient id, and for matched
/// ones pull the ingredient doc from the server (new synonyms land in the
/// cache); if the doc was deleted meanwhile, re-resolve and fix the item.
Future<void> _resolveAfterUse(
  DocumentReference<Map<String, dynamic>> ref,
  Suggestion s,
  String lang,
) async {
  if (s.ingredientId == kPendingIngredient) {
    // Shopping-list items are resolved by a server trigger; elsewhere (a
    // recipe's ingredients) the app still asks the function itself.
    await resolvePendingItem(ref, s.displayName, lang, useFunction: ref.parent.id != 'shopping_list');
    return;
  }
  final id = await IngredientIndex.instance
      .refreshAfterUse(s.ingredientId, s.displayName, lang);
  if (id == s.ingredientId) return;
  // ingredientId changed (doc was deleted + re-resolved) — also update category.
  final updates = <String, dynamic>{'ingredientId': id};
  if (id != kPendingIngredient && id != kUnknownIngredient) {
    // Looking up a known id's category, not offering suggestions — the
    // `suggest` filter would only hide the very doc we're after.
    final candidates = await IngredientIndex.instance
        .match(s.displayName, lang, includeUnsuggested: true);
    final matched = candidates.where((m) => m.id == id).firstOrNull;
    if (matched != null) updates['category'] = matched.category(lang);
  }
  try {
    await ref.update(updates);
  } catch (_) {}
}
