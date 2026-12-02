import 'dart:math';

import 'package:flutter_test/flutter_test.dart';

import 'package:couple_planner/features/money/models/split_mode.dart';
import 'package:couple_planner/features/money/services/split_calculator.dart';

int _sum(Iterable<int> values) => values.fold(0, (a, b) => a + b);

void main() {
  group('splitByWeights', () {
    test('splits evenly and never loses a cent', () {
      expect(splitByWeights(1000, {'a': 1, 'b': 1, 'c': 1}, seed: 'e1'),
          {'a': 334, 'b': 333, 'c': 333});
      expect(_sum(splitByWeights(1000, {'a': 1, 'b': 1, 'c': 1}, seed: 'e1').values),
          1000);
    });

    test('rotates the leftover cent between expenses', () {
      final winners = <String>{};
      for (var i = 0; i < 40; i++) {
        final split = splitByWeights(1000, {'a': 1, 'b': 1, 'c': 1}, seed: 'e$i');
        winners.add(split.entries.firstWhere((e) => e.value == 334).key);
      }
      // Deterministic per seed, but not always the same person.
      expect(winners.length, greaterThan(1));
    });

    test('is deterministic for the same seed', () {
      final a = splitByWeights(9997, {'x': 3, 'y': 5, 'z': 7}, seed: 'abc');
      final b = splitByWeights(9997, {'x': 3, 'y': 5, 'z': 7}, seed: 'abc');
      expect(a, b);
    });

    test('honours weights', () {
      expect(splitByWeights(2500, {'a': 2, 'b': 1, 'c': 1}),
          {'a': 1250, 'b': 625, 'c': 625});
    });

    test('a zero weight never receives anything', () {
      final split = splitByWeights(1000, {'a': 1, 'b': 1, 'c': 0});
      expect(split['c'], 0);
    });

    test('property: always sums exactly, never negative', () {
      final random = Random(7);
      for (var i = 0; i < 20000; i++) {
        final amount = random.nextInt(10000000) + 1;
        final count = random.nextInt(8) + 1;
        final weights = <String, int>{
          for (var p = 0; p < count; p++) 'p$p': random.nextInt(11),
        };
        if (_sum(weights.values) == 0) continue;
        final split = splitByWeights(amount, weights, seed: 'i$i');
        expect(_sum(split.values), amount);
        expect(split.values.every((v) => v >= 0), isTrue);
      }
    });

    test('rejects impossible input', () {
      expect(() => splitByWeights(100, {'a': 0}), throwsArgumentError);
      expect(() => splitByWeights(-1, {'a': 1}), throwsArgumentError);
      expect(() => splitByWeights(100, {'a': -1, 'b': 2}), throwsArgumentError);
    });
  });

  group('resolveShares', () {
    test('percent mode uses basis points and sums exactly', () {
      final shares = resolveShares(
        mode: SplitMode.percent,
        amount: 10000,
        input: {'a': 3333, 'b': 3333, 'c': 3334},
      );
      expect(_sum(shares.values), 10000);
      expect(shares, {'a': 3333, 'b': 3333, 'c': 3334});
    });

    test('exact mode passes the numbers through', () {
      final shares = resolveShares(
        mode: SplitMode.exact,
        amount: 3000,
        input: {'a': 1000, 'b': 2000},
      );
      expect(shares, {'a': 1000, 'b': 2000});
    });

    test('adjustment mode splits the remainder evenly', () {
      // 30.00 total, Lisa had 3.00 extra: 27.00 split evenly is 13.50 each.
      final shares = resolveShares(
        mode: SplitMode.adjustment,
        amount: 3000,
        input: {'lisa': 300, 'tom': 0},
      );
      expect(shares, {'lisa': 1650, 'tom': 1350});
      expect(_sum(shares.values), 3000);
    });

    test('shares may be fractional', () {
      // 1.5 : 1 out of 30.00 is 18.00 : 12.00.
      final shares = resolveShares(
        mode: SplitMode.shares,
        amount: 3000,
        input: {'a': 1.5, 'b': 1},
      );
      expect(shares, {'a': 1800, 'b': 1200});
      expect(_sum(shares.values), 3000);
    });

    test('fractional shares below one still split exactly', () {
      final shares = resolveShares(
        mode: SplitMode.shares,
        amount: 1000,
        input: {'a': 0.4, 'b': 0.6},
      );
      expect(_sum(shares.values), 1000);
      expect(shares['a'], 400);
      expect(shares['b'], 600);
    });

    test('shares mode weights people', () {
      final shares = resolveShares(
        mode: SplitMode.shares,
        amount: 1200,
        input: {'couple': 2, 'single': 1},
      );
      expect(shares, {'couple': 800, 'single': 400});
    });
  });

  group('validateSplit', () {
    test('accepts a valid even split', () {
      expect(
        validateSplit(mode: SplitMode.equal, amount: 100, input: {'a': 1}),
        isNull,
      );
    });

    test('accepts fractional shares that round to nothing individually', () {
      // Rounding each share first would read these as 0 and 1.
      expect(
        validateSplit(
            mode: SplitMode.shares, amount: 1000, input: {'a': 0.4, 'b': 0.6}),
        isNull,
      );
    });

    test('rejects a shares split where nobody has any', () {
      expect(
        validateSplit(
            mode: SplitMode.shares, amount: 1000, input: {'a': 0, 'b': 0}),
        isNotNull,
      );
    });

    test('rejects percentages that miss 100', () {
      expect(
        validateSplit(
            mode: SplitMode.percent, amount: 100, input: {'a': 5000, 'b': 4999}),
        isNotNull,
      );
      expect(
        validateSplit(
            mode: SplitMode.percent, amount: 100, input: {'a': 5000, 'b': 5000}),
        isNull,
      );
    });

    test('rejects exact amounts that miss the total', () {
      expect(
        validateSplit(mode: SplitMode.exact, amount: 1000, input: {'a': 999}),
        isNotNull,
      );
    });

    test('rejects adjustments larger than the total', () {
      expect(
        validateSplit(
            mode: SplitMode.adjustment, amount: 1000, input: {'a': 2000, 'b': 0}),
        isNotNull,
      );
    });

    test('rejects an adjustment that leaves a negative share', () {
      expect(
        validateSplit(
            mode: SplitMode.adjustment,
            amount: 1000,
            input: {'a': 900, 'b': -900}),
        isNotNull,
      );
    });

    test('rejects an empty or zero-amount split', () {
      expect(validateSplit(mode: SplitMode.equal, amount: 0, input: {'a': 1}),
          isNotNull);
      expect(validateSplit(mode: SplitMode.equal, amount: 100, input: {}),
          isNotNull);
    });
  });
}
