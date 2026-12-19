import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:couple_planner/core/firebase.dart';

/// Deleting a recipe and everything hanging off it.
///
/// Firestore does **not** cascade: deleting a recipe document leaves its
/// `ingredients` subcollection behind as orphaned docs that no query will ever
/// surface again (but that still cost storage). Every path that removes a
/// recipe must therefore delete the subcollection explicitly — which is why
/// this lives in one place rather than being repeated at each call site.
///
/// Images are *not* handled here: the `deleteRecipeImages` Cloud Function
/// (onDocumentDeleted) clears `groups/{groupId}/recipes/{recipeId}/` from
/// Storage on its own.

/// Firestore's hard cap on writes in a single [WriteBatch].
const int _kMaxBatchWrites = 500;

/// Commits [refs] as deletes, splitting across batches so the 500-write cap
/// can't be hit by a recipe with many ingredients and cooking plans.
Future<void> _deleteAll(
  FirebaseFirestore db,
  List<DocumentReference<Map<String, dynamic>>> refs,
) async {
  for (var i = 0; i < refs.length; i += _kMaxBatchWrites) {
    final batch = db.batch();
    for (final ref in refs.skip(i).take(_kMaxBatchWrites)) {
      batch.delete(ref);
    }
    await batch.commit();
  }
}

/// Deletes a group recipe: its `ingredients` subcollection, any cooking plans
/// referencing it, and the recipe document itself.
///
/// The recipe doc goes in the **first** batch with them. A batch is all or
/// nothing, so when the recipe delete is refused (the rules said no) nothing
/// else is deleted either; earlier the ingredients and plans went first and a
/// refused delete left the recipe standing without them. Only a recipe with
/// more than 499 ingredients and plans spans several batches.
Future<void> deleteGroupRecipe({
  required String groupId,
  required String recipeId,
}) async {
  final db = firestore;
  final groupRef = db.collection('groups').doc(groupId);
  final recipeRef = groupRef.collection('recipes').doc(recipeId);

  final results = await Future.wait([
    recipeRef.collection('ingredients').get(),
    groupRef
        .collection('cooking_plan')
        .where('recipe', isEqualTo: recipeId)
        .get(),
  ]);

  await _deleteAll(db, [
    recipeRef,
    for (final snap in results) ...snap.docs.map((d) => d.reference),
  ]);
}

/// Deletes a public recipe together with its `ingredients` subcollection.
/// Requires the caller to have `editPublicRecipes`.
Future<void> deletePublicRecipe({
  required String publicRecipeId,
}) async {
  final db = firestore;
  final publicRef = db.collection('public_recipes').doc(publicRecipeId);

  final ings = await publicRef.collection('ingredients').get();
  await _deleteAll(db, ings.docs.map((d) => d.reference).toList());
  await publicRef.delete();
}
