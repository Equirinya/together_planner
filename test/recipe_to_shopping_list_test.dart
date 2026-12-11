import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:couple_planner/core/firebase.dart';
import 'package:couple_planner/features/ingredients/models/ingredients.dart';
import 'package:couple_planner/features/ingredients/services/units_cache.dart';
import 'package:couple_planner/features/recipes/services/meal_plan_service.dart';
import 'package:couple_planner/features/recipes/widgets/add_to_shopping_list_dialog.dart';

// What a recipe's ingredients turn into on the shopping list: the recipe's own
// names and notes, never the matched base ingredient's name, and no water.
void main() {
  late FakeFirebaseFirestore db;
  late DocumentReference<Map<String, dynamic>> group;

  setUp(() async {
    db = FakeFirebaseFirestore();
    firestore = db;
    group = db.collection('groups').doc('g');
    await db.collection('ingredients').doc('tomato').set({
      'name': {'en': 'Tomatoes', 'de': 'Tomaten'},
      'category': 'fruits_and_vegetables',
    });
    await db.collection('ingredients').doc('water').set({
      'name': {'en': 'Water', 'de': 'Wasser'},
      'category': 'beverages',
    });
    final ingredients = group.collection('recipes').doc('r').collection('ingredients');
    await ingredients.add({'ingredientId': 'tomato', 'displayName': 'Dosentomaten', 'quantity': {}});
    await ingredients.add({'ingredientId': 'tomato', 'displayName': 'Tomaten', 'description': 'gestückelt', 'quantity': {}});
    await ingredients.add({'ingredientId': 'water', 'displayName': 'Wasser', 'quantity': {}});
  });

  test('the list gets the recipe\'s own names and notes, and water is not ticked at first', () async {
    final rows = await AddToShoppingListDialogState.loadRows(group, 'r', lang: 'de');
    final byName = {for (final r in rows) '${r.name}|${r.description}': r};
    expect(byName.keys, containsAll(['Dosentomaten|', 'Tomaten|gestückelt', 'Wasser|']));
    expect(byName['Dosentomaten|']!.added, isTrue);
    expect(byName['Tomaten|gestückelt']!.added, isTrue);
    expect(byName['Wasser|']!.added, isFalse);
  });

  test('water is ticked again once the recent plans mostly added it', () async {
    final water = await group.collection('shopping_list').add({'ingredientId': 'water', 'displayName': 'Wasser'});
    for (final (i, itemIds) in [[water.id], [water.id], <String>[]].indexed) {
      await group.collection('cooking_plan').add({
        'recipe': 'r',
        'plannedFor': Timestamp.fromDate(DateTime(2026, 12, 1 + i)),
        'itemIds': itemIds,
      });
    }
    final rows = await AddToShoppingListDialogState.loadRows(group, 'r', lang: 'de');
    expect(rows.firstWhere((r) => r.name == 'Wasser').added, isTrue);
  });

  test('water is recognised by its matched ingredient or its own word, mineral water is not', () {
    expect(isWater('Leitungswasser', null), isTrue);
    expect(isWater('Warmes Wasser', {'name': {'en': 'Water'}}), isTrue);
    expect(isWater('Mineralwasser', {'name': {'en': 'Mineral water'}}), isFalse);
  });

  test('the meal planner keeps notes and only merges the same item', () async {
    final plan1 = group.collection('cooking_plan').doc('p1');
    final plan2 = group.collection('cooking_plan').doc('p2');
    await plan1.set({});
    await plan2.set({});
    MealPlanIngredientRow row(String name, String description) => MealPlanIngredientRow(
          id: 'tomato', name: name, description: description, category: 'fruits_and_vegetables',
          unit: 'pcs', base: {'pcs': 1}, added: true);
    MealPlanRecipeSection section(DocumentReference<Map<String, dynamic>> plan, List<MealPlanIngredientRow> rows) =>
        MealPlanRecipeSection(
          date: DateTime(2026, 12, 12), recipeId: 'r', recipeName: 'R', images: const [],
          planRef: plan, baseServings: 2, servings: 2, rows: rows);

    await applyIngredientContributions(group: group, sections: [
      section(plan1, [row('Dosentomaten', ''), row('Tomaten', 'gestückelt')]),
      section(plan2, [row('Tomaten', 'gestückelt')]),
    ]);

    final items = (await group.collection('shopping_list').get()).docs.map((d) => d.data()).toList();
    expect(items.map((i) => '${i['displayName']}|${i['description']}|${(i['quantity'] as Map)['pcs']}'),
        unorderedEquals(['Dosentomaten||1', 'Tomaten|gestückelt|2']));
  });

  test('flour in kg from one recipe and in g from another becomes one amount in g', () async {
    UnitsCache.instance.putForTest(UnitModel('g', {'de': {'singular': 'g', 'plural': 'g'}}, {}));
    UnitsCache.instance.putForTest(UnitModel('kg', {'de': {'singular': 'kg', 'plural': 'kg'}}, {}));
    addTearDown(UnitsCache.instance.dispose);
    final plan1 = group.collection('cooking_plan').doc('p1');
    final plan2 = group.collection('cooking_plan').doc('p2');
    await plan1.set({});
    await plan2.set({});
    MealPlanRecipeSection section(DocumentReference<Map<String, dynamic>> plan, Map<String, num> amount) =>
        MealPlanRecipeSection(
          date: DateTime(2026, 12, 12), recipeId: 'r', recipeName: 'R', images: const [],
          planRef: plan, baseServings: 2, servings: 2, rows: [
            MealPlanIngredientRow(id: 'flour', name: 'Mehl', description: '', category: 'baking_ingredients',
                unit: 'g', base: amount, added: true),
          ]);

    await applyIngredientContributions(group: group, sections: [
      section(plan1, {'kg': 1.2}),
      section(plan2, {'g': 500}),
    ]);

    final items = (await group.collection('shopping_list').get()).docs;
    expect(items, hasLength(1));
    expect(items.single['quantity'], {'g': 1700});
    // Each plan records its own share in the same unit, so removing one plan
    // later takes off exactly its part.
    expect((await plan1.get())['quantities'], [{'g': 1200}]);
    expect((await plan2.get())['quantities'], [{'g': 500}]);
  });
}
