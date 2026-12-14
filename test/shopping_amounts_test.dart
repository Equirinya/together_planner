// Every way an amount gets onto, changes on, or comes off the shopping list,
// with items stored in kg, in g, without an amount, and with two units.
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:couple_planner/core/firebase.dart';
import 'package:couple_planner/features/ingredients/models/ingredients.dart';
import 'package:couple_planner/features/ingredients/services/item_writer.dart';
import 'package:couple_planner/features/ingredients/services/units_cache.dart';
import 'package:couple_planner/features/recipes/services/meal_plan_service.dart';

UnitModel unit(String id, [List<String> words = const []]) => UnitModel(id, {
      'en': {'singular': id, 'plural': id},
    }, {
      'en': [id, ...words],
    });

const pcs = kDefaultUnitId;

void main() {
  late FakeFirebaseFirestore db;
  late DocumentReference<Map<String, dynamic>> groupDoc;
  late CollectionReference<Map<String, dynamic>> list;

  setUp(() {
    for (final u in [unit('g'), unit('kg'), unit('ml'), unit('l'), unit(pcs, ['pcs'])]) {
      UnitsCache.instance.putForTest(u);
    }
    db = FakeFirebaseFirestore();
    firestore = db;
    groupDoc = db.collection('groups').doc('g1');
    list = groupDoc.collection('shopping_list');
  });
  tearDown(UnitsCache.instance.dispose);

  Future<String> item(String name, Map<String, num>? quantity, {bool done = false, Map<String, dynamic>? manual}) async {
    final ref = await list.add({
      'ingredientId': 'ing-${name.toLowerCase()}',
      'displayName': name,
      'description': '',
      'quantity': quantity,
      'doneAt': done ? Timestamp.now() : null,
      'category': '',
      if (manual != null) 'manualQuantities': manual,
    });
    return ref.id;
  }

  Future<Map<String, dynamic>?> read(String id) async => (await list.doc(id).get()).data();

  // The fake Firestore merges a map written with update() into the one
  // stored, where the real one replaces it. So {kg: 4} updated to {g: 4500}
  // reads back as {kg: 4, g: 4500} here; the g entry is what was written.
  Future<num?> grams(String id) async => ((await read(id))!['quantity'] as Map)['g'] as num?;

  group('amounts are read and summed in g and ml', () {
    test('kg and g combine, units that do not convert stay side by side', () {
      final u = UnitsCache.instance;
      expect(u.readAmounts({'kg': 4, 'g': 500}), {'g': 4500});
      expect(u.addAmounts({'kg': 4}, {'g': 500}), {'g': 4500});
      expect(u.addAmounts({pcs: 2}, {'g': 200}), {pcs: 2, 'g': 200});
      expect(u.addAmounts(null, {'l': 0.5}), {'ml': 500});
      expect(u.addAmounts({'g': 0.1}, {'g': 0.2}), {'g': 0.3});
      expect(u.readAmounts({'g': null, 'kg': 0}), isEmpty);
    });

    test('subtracting works across kg and g and drops what reaches zero', () {
      final u = UnitsCache.instance;
      expect(u.subtractAmounts({'kg': 4.5}, {'g': 500}), {'g': 4000});
      expect(u.subtractAmounts({'g': 300}, {'g': 500}), isEmpty);
      expect(u.subtractAmounts({pcs: 2, 'g': 200}, {'g': 200}), {pcs: 2});
      expect(u.subtractAmounts({pcs: 2}, {'g': 200}), {pcs: 2});
    });
  });

  group('adding by name', () {
    Future<void> add(String name, {num? qty, String unitId = pcs}) async {
      final current = (await list.get()).docs.map((d) => {...d.data(), 'id': d.id}).toList();
      await addSuggestionToList(
        Suggestion(ingredientId: 'ing-$name', displayName: name, description: '', unitId: unitId, quantity: qty),
        listRef: list,
        lang: 'en',
        currentItems: current,
      );
    }

    test('500 g joins an item kept in kg (the reported bug)', () async {
      final id = await item('Flour', {'kg': 4});
      await add('Flour', qty: 500, unitId: 'g');
      expect(await grams(id), 4500);
      expect((await list.get()).docs, hasLength(1));
    });

    test('an amount joins an item without one', () async {
      final id = await item('Flour', null);
      await add('flour', qty: 1, unitId: 'kg');
      expect((await read(id))!['quantity'], {'g': 1000});
      expect((await list.get()).docs, hasLength(1));
    });

    test('an amount in another unit sits next to the first, on the same row', () async {
      final id = await item('Onion', {pcs: 2});
      await add('Onion', qty: 200, unitId: 'g');
      expect((await read(id))!['quantity'], {pcs: 2, 'g': 200});
    });

    test('adding the name again adds one step, not one gram', () async {
      final grams = await item('Flour', {'g': 500});
      final pieces = await item('Onion', {pcs: 2});
      final kilos = await item('Potatoes', {'g': 4000});
      final none = await item('Milk', null);
      await add('Flour');
      await add('Onion');
      await add('Potatoes');
      await add('Milk');
      expect((await read(grams))!['quantity'], {'g': 550});
      expect((await read(pieces))!['quantity'], {pcs: 3});
      expect((await read(kilos))!['quantity'], {'g': 4250});
      expect((await read(none))!['quantity'], {pcs: 2});
    });

    test('the suggestion shows what a tap adds', () {
      Suggestion bare(String name) => Suggestion(ingredientId: 'x', displayName: name, description: '', unitId: pcs);
      expect(addedAmount(bare('Flour'), {'quantity': {'g': 500}}), {'g': 50});
      expect(addedAmount(bare('Flour'), {'quantity': {'kg': 4}}), {'g': 250});
      expect(
        addedAmount(
          Suggestion(ingredientId: 'x', displayName: 'Flour', description: '', unitId: 'kg', quantity: 1),
          {'quantity': {'g': 500}},
        ),
        {'g': 1000},
      );
    });

    test('a ticked-off item with the same name is not added to', () async {
      final done = await item('Flour', {'g': 500}, done: true);
      final current = (await list.get()).docs.map((d) => {...d.data(), 'id': d.id}).toList();
      final target = combineTarget(
        Suggestion(ingredientId: 'x', displayName: 'Flour', description: '', unitId: 'g', quantity: 100),
        current,
      );
      expect(target, isNull);
      expect((await read(done))!['quantity'], {'g': 500});
    });
  });

  group('adding a meal plan', () {
    Future<DocumentReference<Map<String, dynamic>>> plan(String id) async {
      final ref = groupDoc.collection('cooking_plan').doc(id);
      await ref.set({'recipe': 'r-$id'});
      return ref;
    }

    MealPlanRecipeSection section(DocumentReference<Map<String, dynamic>> planRef, String name, Map<String, num?> amount) =>
        MealPlanRecipeSection(
          date: DateTime(2026, 12, 14),
          recipeId: 'r',
          recipeName: 'Recipe',
          images: const [],
          planRef: planRef,
          baseServings: 2,
          servings: 2,
          rows: [
            MealPlanIngredientRow(
                id: 'ing-${name.toLowerCase()}', name: name, description: '', category: '', unit: pcs, base: amount, added: true),
          ],
        );

    test('500 g from a recipe joins 4 kg already on the list', () async {
      final id = await item('Flour', {'kg': 4});
      await applyIngredientContributions(group: groupDoc, sections: [section(await plan('p1'), 'Flour', {'g': 500})]);
      expect(await grams(id), 4500);
    });

    test('0,5 kg and 300 g from two recipes add up, and match the name in any case', () async {
      final id = await item('Flour', null);
      await applyIngredientContributions(group: groupDoc, sections: [
        section(await plan('p1'), 'flour', {'kg': 0.5}),
        section(await plan('p2'), 'Flour', {'g': 300}),
      ]);
      expect((await read(id))!['quantity'], {'g': 800});
      expect((await list.get()).docs, hasLength(1));
    });
  });

  group('removing a planned recipe', () {
    Future<DocumentReference<Map<String, dynamic>>> plan(String id, List<String> itemIds, List<Map<String, num>> q) async {
      final ref = groupDoc.collection('cooking_plan').doc(id);
      await ref.set({'recipe': 'r', 'itemIds': itemIds, 'quantities': q});
      return ref;
    }

    test('takes its grams off an item kept in kg', () async {
      final id = await item('Flour', {'kg': 4.5});
      await removeCookingPlan(groupDoc, await plan('p1', [id], [{'g': 500}]));
      expect(await grams(id), 4000);
    });

    test('deletes an item only the plan put there', () async {
      final id = await item('Flour', {'g': 500});
      await removeCookingPlan(groupDoc, await plan('p1', [id], [{'g': 500}]));
      expect(await read(id), isNull);
    });

    test('keeps an item someone added by hand, without an amount', () async {
      final id = await item('Flour', null, manual: {'u1': {}});
      await removeCookingPlan(groupDoc, await plan('p1', [id], [{}]));
      expect(await read(id), isNotNull);
    });

    test('keeps an item another plan still needs', () async {
      final id = await item('Salt', null);
      await plan('p2', [id], [{}]);
      await removeCookingPlan(groupDoc, await plan('p1', [id], [{}]));
      expect(await read(id), isNotNull);
    });

    test('leaves ticked-off items alone', () async {
      final id = await item('Flour', {'g': 500}, done: true);
      await removeCookingPlan(groupDoc, await plan('p1', [id], [{'g': 500}]));
      expect((await read(id))!['quantity'], {'g': 500});
    });

  });
}
