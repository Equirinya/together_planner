import 'dart:math';

import 'package:flutter_test/flutter_test.dart';

import 'package:couple_planner/features/money/services/settlement_solver.dart';

/// Applies a plan and returns the resulting balances.
Map<String, int> _apply(Map<String, int> net, List<Payment> payments) {
  final after = Map<String, int>.of(net);
  for (final p in payments) {
    after[p.from] = (after[p.from] ?? 0) + p.amount;
    after[p.to] = (after[p.to] ?? 0) - p.amount;
  }
  return after;
}

/// Brute-force minimum: n minus the largest number of disjoint zero-sum
/// subsets. Exponential, so only used on small inputs in tests.
int _bruteForceMinimum(List<int> values) {
  final v = values.where((x) => x != 0).toList();
  final n = v.length;
  if (n == 0) return 0;
  final full = (1 << n) - 1;
  final sums = List<int>.filled(1 << n, 0);
  for (var mask = 1; mask <= full; mask++) {
    var index = 0;
    final lowest = mask & -mask;
    var probe = lowest;
    while (probe > 1) {
      probe >>= 1;
      index++;
    }
    sums[mask] = sums[mask ^ lowest] + v[index];
  }
  final dp = List<int>.filled(1 << n, -1);
  dp[0] = 0;
  for (var mask = 1; mask <= full; mask++) {
    final lowest = mask & -mask;
    var best = -1;
    for (var sub = mask; sub > 0; sub = (sub - 1) & mask) {
      if (sub & lowest == 0) continue;
      if (sums[sub] != 0) continue;
      if (dp[mask ^ sub] < 0) continue;
      if (dp[mask ^ sub] + 1 > best) best = dp[mask ^ sub] + 1;
    }
    dp[mask] = best;
  }
  return n - dp[full];
}

void main() {
  group('minimalSettlement', () {
    test('an already settled group needs no payments', () {
      expect(minimalSettlement({'a': 0, 'b': 0}).payments, isEmpty);
      expect(minimalSettlement(const <String, int>{}).payments, isEmpty);
    });

    test('two people settle in one payment', () {
      final plan = minimalSettlement({'a': 1000, 'b': -1000});
      expect(plan.length, 1);
      expect(plan.payments.single.from, 'b');
      expect(plan.payments.single.to, 'a');
      expect(plan.payments.single.amount, 1000);
    });

    test('finds the zero-sum group a naive greedy would miss', () {
      // {+50, -20, -30} is one zero-sum group: two payments, not three.
      final plan = minimalSettlement({'a': 5000, 'b': -2000, 'c': -3000});
      expect(plan.length, 2);
      expect(plan.optimal, isTrue);
    });

    test('splits into independent pairs instead of chaining', () {
      final plan =
          minimalSettlement({'a': 1000, 'b': -1000, 'c': 1000, 'd': -1000});
      expect(plan.length, 2);
    });

    test('one debtor paying three creditors needs three payments', () {
      final plan =
          minimalSettlement({'a': 100, 'b': 100, 'c': 100, 'd': -300});
      expect(plan.length, 3);
    });

    test('property: the plan always settles everyone, and is minimal', () {
      final random = Random(11);
      for (var i = 0; i < 3000; i++) {
        final n = random.nextInt(8) + 2;
        final values = <int>[];
        for (var p = 0; p < n - 1; p++) {
          values.add(random.nextInt(1601) - 800);
        }
        values.add(-values.fold<int>(0, (a, b) => a + b));
        final net = <String, int>{
          for (var p = 0; p < n; p++) 'p$p': values[p],
        };

        final plan = minimalSettlement(net);
        final after = _apply(net, plan.payments);

        expect(after.values.every((v) => v == 0), isTrue,
            reason: 'plan did not settle $net');
        expect(plan.payments.every((p) => p.amount > 0), isTrue);
        expect(plan.payments.every((p) => p.from != p.to), isTrue);

        // Nobody pays more than they owe.
        final paid = <String, int>{};
        for (final p in plan.payments) {
          paid[p.from] = (paid[p.from] ?? 0) + p.amount;
        }
        paid.forEach((id, amount) => expect(amount, -net[id]!));

        expect(plan.length, _bruteForceMinimum(values),
            reason: 'not minimal for $net');
      }
    });

    test('the greedy fallback still settles everyone', () {
      final random = Random(5);
      final values = <int>[];
      for (var p = 0; p < 25; p++) {
        values.add(random.nextInt(2001) - 1000);
      }
      values.add(-values.fold<int>(0, (a, b) => a + b));
      final net = <String, int>{
        for (var p = 0; p < values.length; p++) 'p$p': values[p],
      };
      // Force the fallback path.
      final plan = minimalSettlement(net, maxExact: 0);
      expect(_apply(net, plan.payments).values.every((v) => v == 0), isTrue);
      expect(plan.length, lessThanOrEqualTo(net.values.where((v) => v != 0).length - 1));
    });

    test('is deterministic regardless of map ordering', () {
      const net = {'z': 500, 'a': -200, 'm': -300};
      final reversed = {'m': -300, 'a': -200, 'z': 500};
      final first = minimalSettlement(net).payments;
      final second = minimalSettlement(reversed).payments;
      expect(first.length, second.length);
      for (var i = 0; i < first.length; i++) {
        expect(first[i].from, second[i].from);
        expect(first[i].to, second[i].to);
        expect(first[i].amount, second[i].amount);
      }
    });
  });
  group('shuffle', () {
    // Two people each paid 30 for the same three others: one of the three has
    // to pay both of them.
    String payingTwice(Map<String, int> net, {required bool shuffle}) {
      final plan = minimalSettlement(net, shuffle: shuffle);
      expect(_apply(net, plan.payments).values.every((v) => v == 0), isTrue);
      expect(plan.length, 4);
      final counts = <String, int>{};
      for (final p in plan.payments) {
        counts[p.from] = (counts[p.from] ?? 0) + 1;
      }
      return counts.entries.firstWhere((e) => e.value == 2).key;
    }

    Map<String, int> twoPayers(int round) => {
          'anna': 3000 + round,
          'ben': 3000 - round,
          'carl': -2000,
          'dora': -2000,
          'emil': -2000,
        };

    test('off: the middle id always pays twice', () {
      for (var round = 0; round < 20; round++) {
        expect(payingTwice(twoPayers(round), shuffle: false), 'dora');
      }
    });

    test('on: who pays twice changes with the balances', () {
      final who = {
        for (var round = 0; round < 20; round++)
          payingTwice(twoPayers(round), shuffle: true),
      };
      expect(who, containsAll(['carl', 'dora', 'emil']));
    });

    test('on: the same balances give the same plan in any map order', () {
      const net = {'anna': 3000, 'ben': 3000, 'carl': -2000, 'dora': -2000, 'emil': -2000};
      final reversed = Map.fromEntries(net.entries.toList().reversed);
      final a = minimalSettlement(net, shuffle: true).payments;
      final b = minimalSettlement(reversed, shuffle: true).payments;
      expect([for (final p in a) '${p.from}>${p.to}:${p.amount}'],
          [for (final p in b) '${p.from}>${p.to}:${p.amount}']);
    });

    test('on: still minimal and balancing on random groups', () {
      final random = Random(7);
      for (var t = 0; t < 200; t++) {
        final values = [for (var p = 0; p < 7; p++) random.nextInt(9) * 500 - 2000];
        values.add(-values.fold<int>(0, (a, b) => a + b));
        final net = {for (var p = 0; p < values.length; p++) 'p$p': values[p]};
        final plan = minimalSettlement(net, shuffle: true);
        expect(_apply(net, plan.payments).values.every((v) => v == 0), isTrue);
        expect(plan.length, _bruteForceMinimum(values));
      }
    });
  });
}
