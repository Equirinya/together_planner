import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:couple_planner/features/ingredients/ingredient_parser.dart';
import 'package:couple_planner/features/ingredients/models/ingredients.dart';
import 'package:couple_planner/features/ingredients/services/units_cache.dart';

// Units as the app really has them: test/fixtures/units.json is an export of
// the live /units collection (December 2026). "today" is that list as is;
// "cleaned" is it after firebase/scripts/unitsMigration.js (duplicates merged,
// kg and l added).

const pcs = 'QDXQ6Du2gQgEOoRIRsqJ';
const g = '48vLKX0unxx9kDc1JVKE';
const ml = 'MlvUrzGTbVUImY1KgkRO';
const tbsp = '80h04p9j2XiJbtOabiUJ';
const tsp = 'p6ooKeMDL7K516ejNJWg';
const pinch = 'BjQiMZ1sdJTSa5xcn4fV';
const pack = 'zkaom2M8YuSObWOn2dEO';
const can = 'LUUZNJpmiz6MSoKU1bXF';
const clove = 'CDubrdeoBUD8m67cpN7H';
const bunch = 'cLUGQgR6jGhCuQiD8Vye';
const jar = 'VNd7bNIkkFNR6cKB8cKU';
const bar = 'uwUgwnCr4EHiQsvhJ2Qd';
const sprig = 'IvoBshtwqn1mIJuCXv0Z';
const kg = 'unit_kg';
const l = 'unit_l';
const duplicates = ['rYgyebvoXkP7fL0Br0LP', 'qgHeQYGOCarLDhxdsurU', 'aRPd9rqznKWFTxHBGqUK'];

List<UnitModel> todaysUnits() => [
      for (final u in jsonDecode(File('test/fixtures/units.json').readAsStringSync()) as List)
        UnitModel(
          u['id'] as String,
          Map<String, dynamic>.from(u['name'] as Map? ?? {}),
          Map<String, dynamic>.from(u['synonyms'] as Map? ?? {}),
          (u['defaultIncrement'] as num?) ?? 1,
        ),
    ];

List<UnitModel> cleanedUnits() => [
      ...todaysUnits().where((u) => !duplicates.contains(u.id)),
      UnitModel(kg, {
        'en': {'singular': 'kg', 'plural': 'kg'},
        'de': {'singular': 'kg', 'plural': 'kg'},
      }, {
        'en': ['kg', 'kilogram', 'kilograms', 'kilo', 'kilos'],
        'de': ['kg', 'kilogramm', 'kilo', 'kilos'],
      }, 0.5),
      UnitModel(l, {
        'en': {'singular': 'l', 'plural': 'l'},
        'de': {'singular': 'l', 'plural': 'l'},
      }, {
        'en': ['l', 'liter', 'liters', 'litre', 'litres'],
        'de': ['l', 'liter'],
      }, 0.25),
    ];

void load(List<UnitModel> units) {
  UnitsCache.instance.dispose();
  for (final u in units) {
    UnitsCache.instance.putForTest(u);
  }
}

void main() {
  tearDown(UnitsCache.instance.dispose);

  group('the real unit list', () {
    test('has the expected units and today still lacks kg and l', () {
      final units = todaysUnits();
      expect(units, hasLength(18));
      load(units);
      expect(UnitsCache.instance.matchWord('kg'), isNull);
      expect(UnitsCache.instance.matchWord('l'), isNull);
    });

    test('after the cleanup every word means exactly one unit', () {
      final units = cleanedUnits();
      final owners = <String, Set<String>>{};
      for (final u in units) {
        final words = [
          for (final n in u.name.values) ...[(n as Map)['singular'], n['plural']],
          for (final s in u.synonyms.values) ...(s as List),
        ];
        for (final w in words) {
          owners.putIfAbsent(w.toString().toLowerCase(), () => {}).add(u.id);
        }
      }
      final shared = {
        for (final e in owners.entries)
          if (e.value.length > 1) e.key: e.value,
      };
      expect(shared, isEmpty);
    });

    test('today the duplicates share their words', () {
      load(todaysUnits());
      final pinches = UnitsCache.instance.all.where((u) => u.matches('prise')).map((u) => u.id);
      expect(pinches, hasLength(2));
    });
  });

  group('reading what people and recipes write', () {
    setUp(() => load(cleanedUnits()));

    final cases = <String, (num?, String?, List<String>)>{
      '1,2 kg Weizenmehl': (1.2, kg, ['Weizenmehl']),
      '1.2kg Mehl': (1.2, kg, ['Mehl']),
      '1 Kilo Kartoffeln': (1, kg, ['Kartoffeln']),
      '1200g Mehl': (1200, g, ['Mehl']),
      '250 Gramm Butter': (250, g, ['Butter']),
      '500 ml Milch': (500, ml, ['Milch']),
      '1 l Milch': (1, l, ['Milch']),
      '1,5 Liter Wasser': (1.5, l, ['Wasser']),
      '2 EL Öl': (2, tbsp, ['Öl']),
      '2 Esslöffel Zucker': (2, tbsp, ['Zucker']),
      '1 TL Salz': (1, tsp, ['Salz']),
      '1 Prise Salz': (1, pinch, ['Salz']),
      '1 Msp Muskat': (1, pinch, ['Muskat']),
      '1 Pck. Vanillezucker': (1, pack, ['Vanillezucker']),
      '1 Päckchen Backpulver': (1, pack, ['Backpulver']),
      '2 Dosen Tomaten': (2, can, ['Tomaten']),
      '3 Zehen Knoblauch': (3, clove, ['Knoblauch']),
      '1 Bund Petersilie': (1, bunch, ['Petersilie']),
      '2 Zweige Rosmarin': (2, sprig, ['Rosmarin']),
      '1 Glas Gurken': (1, jar, ['Gurken']),
      '1 Tafel Schokolade': (1, bar, ['Schokolade']),
      '2 Stk Eier': (2, pcs, ['Eier']),
      '2 Eier': (2, null, ['Eier']),
      'Mehl 500g': (500, g, ['Mehl']),
      'Dose Tomaten': (null, can, ['Tomaten']),
      'Tomaten gestückelt': (null, null, ['Tomaten', 'gestückelt']),
    };
    for (final MapEntry(key: input, value: (qty, unit, rest)) in cases.entries) {
      test(input, () {
        final parsed = parseInput(input);
        expect(parsed.quantity, qty);
        expect(parsed.unitId, unit);
        expect(parsed.remaining, rest);
      });
    }
  });

  group('showing amounts', () {
    setUp(() => load(cleanedUnits()));
    String f(num qty, String? unit, [String lang = 'de']) => UnitsCache.instance.format(qty, unit, lang);

    test('grams switch to kg from 1000 up', () {
      expect(f(1200, g), '1,2 kg');
      expect(f(1200, g, 'en'), '1.2 kg');
      expect(f(1000, g), '1 kg');
      expect(f(999, g), '999 g');
      expect(f(2500, g), '2,5 kg');
      expect(f(1234, g), '1,23 kg');
    });

    test('kg under 1 shows as grams', () {
      expect(f(0.5, kg), '500 g');
      expect(f(0.25, kg), '250 g');
      expect(f(1.5, kg), '1,5 kg');
      expect(f(1, kg), '1 kg');
    });

    test('millilitres and litres work the same way', () {
      expect(f(1500, ml), '1,5 l');
      expect(f(0.25, l), '250 ml');
      expect(f(2, l), '2 l');
      expect(f(200, ml), '200 ml');
    });

    test('rounding never leaves 1000 g or long decimals', () {
      expect(f(999.999, g), '1 kg');
      expect(f(999.4, g), '999 g');
      expect(f(333.3333, g), '333 g');
      expect(f(2.5, g), '2,5 g');
      expect(f(0.333333, kg), '333 g');
      expect(f(1 / 3, pcs), '0,33 Stk');
    });

    test('scaled recipe amounts read naturally', () {
      // 1.2 kg flour for 2, shown for 3 and for 1.
      expect(f(1.2 * 3 / 2, kg), '1,8 kg');
      expect(f(1.2 * 1 / 2, kg), '600 g');
      expect(f(250 * 4 / 2, g), '500 g');
    });

    test('other units keep their own name, singular or plural', () {
      expect(f(1, can), '1 Dose');
      expect(f(2, can), '2 Dosen');
      expect(f(2, can, 'en'), '2 cans');
      expect(f(0.5, tsp), '0,5 TL');
      expect(f(3, clove), '3 Zehen');
      expect(f(2, pcs), '2 Stk');
    });

    test('an unknown or missing unit falls back to pieces', () {
      expect(f(3, 'gone'), '3 Stk');
      expect(f(3, null), '3 Stk');
    });

    test('before kg and l exist, large amounts still read as kg and l', () {
      load(todaysUnits());
      expect(f(1200, g), '1,2 kg');
      expect(f(1500, ml), '1,5 l');
      expect(f(500, g), '500 g');
    });
  });

  group('adding amounts up', () {
    setUp(() => load(cleanedUnits()));

    test('kg and g add up in grams', () {
      expect(UnitsCache.instance.inSmallUnits({kg: 1.2, g: 500}), {g: 1700});
    });

    test('l and ml add up in millilitres, other units stay as they are', () {
      expect(UnitsCache.instance.inSmallUnits({l: 0.5, ml: 250, tbsp: 1}), {ml: 750, tbsp: 1});
    });

    test('nothing to convert', () {
      expect(UnitsCache.instance.inSmallUnits({}), isEmpty);
      expect(UnitsCache.instance.inSmallUnits({can: 2}), {can: 2});
    });
  });

  group('the unit picker', () {
    test('after the cleanup: everyday units in order, the rest alphabetically', () {
      load(cleanedUnits());
      final picker = UnitsCache.instance.forPicker('de');
      expect(picker.common.map((u) => u.id), [pcs, g, kg, ml, l, tbsp, tsp, pinch, pack, can, bunch, clove, jar, 'NjL00WVjcszBxF5RvYVO']);
      expect(picker.other.map((u) => u.display('de', 1)), ['Stange', 'Tafel', 'Zweig']);
    });

    test('today: each duplicate shows up once among the everyday units', () {
      load(todaysUnits());
      final picker = UnitsCache.instance.forPicker('de');
      final all = [...picker.common, ...picker.other];
      expect(all, hasLength(18));
      expect(picker.common.where((u) => u.matches('prise')), hasLength(1));
      expect(picker.common.where((u) => u.matches('el')), hasLength(1));
    });
  });
}
