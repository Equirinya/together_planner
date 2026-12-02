import 'package:flutter_test/flutter_test.dart';

import 'package:couple_planner/features/ingredients/ingredient_parser.dart';
import 'package:couple_planner/features/ingredients/models/categories.dart';
import 'package:couple_planner/features/ingredients/models/ingredients.dart';
import 'package:couple_planner/features/ingredients/services/units_cache.dart';

final grams = UnitModel(
  'g',
  {
    'en': {'singular': 'gram', 'plural': 'grams'},
    'de': {'singular': 'Gramm', 'plural': 'Gramm'},
  },
  {
    'en': ['g'],
  },
);
final can = UnitModel(
  'can',
  {
    'en': {'singular': 'can', 'plural': 'cans'},
    'de': {'singular': 'Dose', 'plural': 'Dosen'},
  },
  {},
  1,
);

void main() {
  setUpAll(() {
    UnitsCache.instance.putForTest(grams);
    UnitsCache.instance.putForTest(can);
  });

  group('parseInput', () {
    test('takes a leading number and unit', () {
      final p = parseInput('200 g flour');
      expect(p.quantity, 200);
      expect(p.unitId, 'g');
      expect(p.remaining, ['flour']);
    });

    test('splits a number glued to its unit', () {
      final p = parseInput('flour 200g');
      expect(p.quantity, 200);
      expect(p.unitId, 'g');
      expect(p.remaining, ['flour']);
    });

    test('finds a number and unit in the middle of the input', () {
      final p = parseInput('wheat 500 g flour');
      expect(p.quantity, 500);
      expect(p.unitId, 'g');
      expect(p.remaining, ['wheat', 'flour']);
    });

    test('accepts a unit written before the number', () {
      final p = parseInput('flour g 300');
      expect(p.quantity, 300);
      expect(p.unitId, 'g');
      expect(p.remaining, ['flour']);
    });

    test('reads a comma as a decimal separator', () {
      final p = parseInput('1,5 g salt');
      expect(p.quantity, 1.5);
      expect(p.unitId, 'g');
      expect(p.remaining, ['salt']);
    });

    test('a comma between words still separates them', () {
      expect(parseInput('Eier,Milch').remaining, ['Eier', 'Milch']);
      expect(parseInput('2, Eier').quantity, 2);
      final glued = parseInput('1,5g Mehl');
      expect(glued.quantity, 1.5);
      expect(glued.remaining, ['Mehl']);
    });

    test('a bare number at either end is the amount', () {
      expect(parseInput('3 apples').quantity, 3);
      expect(parseInput('apples 3').quantity, 3);
      expect(parseInput('apples 3').unitId, isNull);
    });

    test('leaves a number inside a name alone', () {
      final p = parseInput('7 up lemonade');
      expect(p.quantity, 7);
      expect(p.remaining, ['up', 'lemonade']);
      final q = parseInput('cola 0 zero');
      expect(q.quantity, isNull);
      expect(q.remaining, ['cola', '0', 'zero']);
    });

    test('strips a unit word without a number', () {
      final p = parseInput('Dose Tomaten');
      expect(p.quantity, isNull);
      expect(p.unitId, 'can');
      expect(p.remaining, ['Tomaten']);
    });

    test('does not strip a lone word that happens to be a unit', () {
      final p = parseInput('can');
      expect(p.unitId, 'can');
      expect(p.remaining, isEmpty);
      final q = parseInput('tomatoes can');
      expect(q.unitId, 'can');
      expect(q.remaining, ['tomatoes']);
    });

    test('plain text passes through untouched', () {
      final p = parseInput('  red   onions ');
      expect(p.quantity, isNull);
      expect(p.unitId, isNull);
      expect(p.remaining, ['red', 'onions']);
    });
  });

  group('nameDescCandidates', () {
    test('the full name comes first, then leading and trailing descriptions', () {
      final c = nameDescCandidates(['red', 'onion', 'large']);
      expect(c.first, (name: 'red onion large', description: ''));
      expect(c, contains((name: 'onion large', description: 'red')));
      expect(c, contains((name: 'red onion', description: 'large')));
      expect(c, contains((name: 'large', description: 'red onion')));
      expect(c, contains((name: 'red', description: 'onion large')));
      expect(c.length, 5);
    });

    test('is empty for no tokens', () {
      expect(nameDescCandidates([]), isEmpty);
    });
  });

  group('subsetCandidates', () {
    test('shrinks from both ends and ends with single words', () {
      expect(subsetCandidates('fresh red onion'), [
        'fresh red onion',
        'red onion',
        'onion',
        'fresh red',
        'fresh',
        'red',
      ]);
    });

    test('drops case-insensitive duplicates', () {
      expect(subsetCandidates('Milk milk'), ['Milk milk', 'milk']);
    });
  });

  group('small helpers', () {
    test('readQuantity reads the single unit entry', () {
      expect(readQuantity({'g': 200}), (unitId: 'g', qty: 200));
      expect(readQuantity({}), isNull);
      expect(readQuantity(null), isNull);
    });

    test('fmtQty drops a trailing .0', () {
      expect(fmtQty(2.0), '2');
      expect(fmtQty(2.5), '2.5');
      expect(fmtQty(3), '3');
    });

    test('capitalize', () {
      expect(capitalize('milk'), 'Milk');
      expect(capitalize(''), '');
    });

    test('categoryRank follows the shopping walk, unknown last', () {
      expect(categoryRank('fruits_and_vegetables'), 0);
      expect(categoryRank('frozen_foods'), lessThan(categoryRank('other')));
      expect(categoryRank(''), categoryRank('other'));
      expect(categoryRank('spaceship_parts'), kCategories.length);
    });
  });

  group('UnitModel', () {
    test('picks singular or plural in the requested language', () {
      expect(grams.display('en', 1), 'gram');
      expect(grams.display('en', 2), 'grams');
      expect(can.display('de', 3), 'Dosen');
      expect(can.display('fr', 3), 'cans');
    });

    test('matches names and synonyms in any language, ignoring case', () {
      expect(grams.matches('G'), isTrue);
      expect(grams.matches('gramm'), isTrue);
      expect(can.matches('Dosen'), isTrue);
      expect(can.matches('cup'), isFalse);
    });

    test('UnitsCache shows the raw id for an unknown unit', () {
      expect(UnitsCache.instance.display('g', 'en', 5), 'grams');
      expect(UnitsCache.instance.display('nope', 'en', 5), 'nope');
      expect(UnitsCache.instance.increment('nope'), 1);
    });
  });

  group('MatchedIngredient', () {
    final milk = MatchedIngredient('milk', {
      'name': {'en': 'Milk', 'de': 'Milch'},
      'synonyms': {
        'de': ['Vollmilch'],
      },
      'category': {'en': 'dairy_and_eggs'},
    });

    test('matches names and synonyms exactly, not as prefixes', () {
      expect(milk.matchesExactly('milch'), isTrue);
      expect(milk.matchesExactly(' VOLLMILCH '), isTrue);
      expect(milk.matchesExactly('mil'), isFalse);
      expect(milk.matchesExactly(''), isFalse);
    });

    test('falls back to english for name and category', () {
      expect(milk.displayName('de'), 'Milch');
      expect(milk.displayName('fr'), 'Milk');
      expect(milk.category('fr'), 'dairy_and_eggs');
      expect(MatchedIngredient('x', {'category': 'beverages'}).category('de'), 'beverages');
    });

    test('is suggestible unless explicitly turned off', () {
      expect(milk.suggest, isTrue);
      expect(MatchedIngredient('fridge', {'suggest': false}).suggest, isFalse);
      expect(milk.defaultUnit, kDefaultUnitId);
    });
  });

  group('Suggestion.fromMap', () {
    test('reads a stored list item', () {
      final s = Suggestion.fromMap({
        'id': 'doc1',
        'ingredientId': 'milk',
        'displayName': 'Milk',
        'quantity': {'l': 2},
        'category': 'dairy_and_eggs',
      });
      expect(s.docId, 'doc1');
      expect(s.unitId, 'l');
      expect(s.quantity, 2);
      expect(s.quantityMap, {'l': 2.0});
    });

    test('an item without a quantity keeps the default unit and stores null', () {
      final s = Suggestion.fromMap({'displayName': 'Bread'});
      expect(s.ingredientId, kUnknownIngredient);
      expect(s.unitId, kDefaultUnitId);
      expect(s.quantity, isNull);
      expect(s.quantityMap, isNull);
    });

    test('keepQuantity: false drops the amount', () {
      final s = Suggestion.fromMap({'quantity': {'g': 100}}, keepQuantity: false);
      expect(s.quantity, isNull);
      expect(s.unitId, kDefaultUnitId);
    });
  });
}
