import 'package:flutter_test/flutter_test.dart';

import 'package:couple_planner/features/ingredients/models/ingredients.dart';
import 'package:couple_planner/features/ingredients/services/units_cache.dart';

UnitModel unit(String id, String en, String de, [List<String> synonyms = const []]) => UnitModel(
      id,
      {
        'en': {'singular': en, 'plural': en},
        'de': {'singular': de, 'plural': de},
      },
      {'en': synonyms},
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
        unit('kg', 'kg', 'kg', ['kilogram']),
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

    test('kg and l add up with g and ml', () {
      expect(UnitsCache.instance.inSmallUnits({'kg': 1.2, 'g': 500, 'pcs': 2}), {'g': 1700, 'pcs': 2});
    });
  });
}
