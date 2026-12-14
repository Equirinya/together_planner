import 'package:flutter_test/flutter_test.dart';

import 'package:couple_planner/features/ingredients/models/ingredients.dart';
import 'package:couple_planner/features/ingredients/services/units_cache.dart';
import 'package:couple_planner/features/recipes/widgets/add_to_shopping_list_dialog.dart' show stepQuantity;

UnitModel unit(String id, String en, String de, [List<String> synonyms = const [], num increment = 1]) =>
    UnitModel(
      id,
      {
        'en': {'singular': en, 'plural': en},
        'de': {'singular': de, 'plural': de},
      },
      {'en': synonyms},
      increment,
    );

void main() {
  tearDown(UnitsCache.instance.dispose);

  test('the unit picker offers the everyday units first, in a fixed order', () {
    // Stored in a random order, like the documents' random ids.
    for (final u in [
      unit('x1', 'handful', 'Handvoll'),
      unit('x2', 'tsp', 'TL'),
      unit('x3', 'kg', 'kg'),
      unit('x4', 'stalk', 'Stange'),
      unit('x7', 'grams', 'Gramm', ['gramm']), // a duplicate of g
      unit('x5', 'g', 'g'),
      unit('x6', 'pcs', 'Stk'),
    ]) {
      UnitsCache.instance.putForTest(u);
    }

    final picker = UnitsCache.instance.forPicker('de');
    expect(picker.common.map((u) => u.display('de', 1)), ['Stk', 'g', 'kg', 'TL']);
    expect(picker.other.map((u) => u.display('de', 1)), ['Gramm', 'Handvoll', 'Stange']);
  });

  group('amounts', () {
    setUp(() {
      for (final u in [
        unit('g', 'g', 'g', ['gram']),
        unit('kg', 'kg', 'kg', ['kilogram'], 0.5),
        unit('ml', 'ml', 'ml'),
        unit('pcs', 'pc', 'Stk'),
      ]) {
        UnitsCache.instance.putForTest(u);
      }
    });

    test('grams and millilitres from 1000 up read as kg and l', () {
      final units = UnitsCache.instance;
      expect(units.format(1200, 'g', 'de'), '1,2 kg');
      expect(units.format(1200, 'g', 'en'), '1.2 kg');
      expect(units.format(250, 'g', 'de'), '250 g');
      expect(units.format(0.5, 'kg', 'de'), '500 g');
      expect(units.format(1.25, 'kg', 'de'), '1,25 kg');
      // No l unit stored yet: still reads as litres.
      expect(units.format(1500, 'ml', 'de'), '1,5 l');
      expect(units.format(2, 'pcs', 'de'), '2 Stk');
      expect(units.format(1 / 3, 'pcs', 'de'), '0,33 Stk');
    });

    test('an editor opens on the amount and unit that is shown', () {
      final units = UnitsCache.instance;
      expect(units.shown(4002, 'g'), (4, 'kg'));
      expect(units.shown(3997, 'g'), (4, 'kg'));
      expect(units.shown(1234, 'g'), (1.23, 'kg'));
      expect(units.shown(0.5, 'kg'), (500, 'g'));
      expect(units.shown(250.4, 'g'), (250, 'g'));
      expect(units.shown(2, 'pcs'), (2, 'pcs'));
    });

    test('+ and - step in the unit that is shown, on round numbers', () {
      // 4 kg stored as grams: a step is a quarter kilo, not one gram.
      expect(stepQuantity({'g': 4000}, 1), {'kg': 4.25});
      expect(stepQuantity({'g': 4002}, -1), {'kg': 3.75});
      expect(stepQuantity({'kg': 6}, 1), {'kg': 6.5});
      // Below a kilo it reads as grams again, and steps in grams.
      expect(stepQuantity({'kg': 1}, -1), {'g': 750});
      expect(stepQuantity({'g': 950}, 1), {'kg': 1});
      expect(stepQuantity({'kg': 0.4}, 1), {'g': 425});
      // Steps grow with the amount, and land on round numbers.
      expect(stepQuantity({'g': 37}, 1), {'g': 40});
      expect(stepQuantity({'g': 37}, -1), {'g': 35});
      expect(stepQuantity({'g': 7}, 1), {'g': 8});
      expect(stepQuantity({'g': 120}, 1), {'g': 130});
      expect(stepQuantity({'g': 300}, 1), {'g': 325});
      // Up and down retrace each other across a change of step size.
      expect(stepQuantity({'g': 200}, 1), {'g': 225});
      expect(stepQuantity({'g': 200}, -1), {'g': 190});
      // Other units use their own increment, never below zero.
      expect(stepQuantity({'pcs': 1}, -1), {'pcs': 0});
      expect(stepQuantity({'pcs': 0}, -1), {'pcs': 0});
      expect(stepQuantity({'pcs': null}, 1), {'pcs': null});
    });

    test('litres work like kilos', () {
      UnitsCache.instance.putForTest(unit('l', 'l', 'l', ['liter']));
      final units = UnitsCache.instance;
      expect(units.shown(1500, 'ml'), (1.5, 'l'));
      expect(units.shown(0.25, 'l'), (250, 'ml'));
      expect(stepQuantity({'ml': 950}, 1), {'l': 1});
      expect(stepQuantity({'l': 1}, -1), {'ml': 750});
      expect(units.format(1500, 'ml', 'de'), '1,5 l');
    });

    test('kg and l add up with g and ml', () {
      expect(UnitsCache.instance.inSmallUnits({'kg': 1.2, 'g': 500, 'pcs': 2}), {'g': 1700, 'pcs': 2});
      expect(UnitsCache.instance.inSmallUnits({'kg': 1.15}), {'g': 1150});
    });
  });
}
