import 'package:flutter_test/flutter_test.dart';

import 'package:couple_planner/features/money/models/money_entry.dart';
import 'package:couple_planner/features/money/models/money_person.dart';
import 'package:couple_planner/features/money/models/split_mode.dart';
import 'package:couple_planner/features/money/services/balance_engine.dart';

MoneyEntry _expense({
  required String id,
  required String description,
  required int amount,
  required Map<String, int> paidBy,
  required Map<String, int> owes,
  DateTime? date,
}) =>
    MoneyEntry(
      id: id,
      type: MoneyEntryType.expense,
      description: description,
      amount: amount,
      currency: 'EUR',
      date: date ?? DateTime(2026, 1, 1),
      paidBy: paidBy,
      splitMode: SplitMode.equal,
      splitInput: {for (final k in owes.keys) k: 1},
      owes: owes,
      createdBy: 'anna',
    );

MoneyEntry _settlement({
  required String id,
  required String from,
  required String to,
  required int amount,
  DateTime? date,
}) =>
    MoneyEntry(
      id: id,
      type: MoneyEntryType.settlement,
      description: '',
      amount: amount,
      currency: 'EUR',
      date: date ?? DateTime(2026, 2, 1),
      paidBy: {from: amount},
      splitMode: SplitMode.settlement,
      splitInput: {to: amount},
      owes: {to: amount},
      createdBy: from,
    );

String _identity(String id) => id;

void main() {
  group('sortMoneyEntriesForDisplay', () {
    MoneyEntry at(String id, DateTime date, DateTime? created) => MoneyEntry(
          id: id,
          type: MoneyEntryType.expense,
          description: id,
          amount: 100,
          currency: 'EUR',
          date: date,
          paidBy: const {'anna': 100},
          splitMode: SplitMode.equal,
          splitInput: const {'anna': 1},
          owes: const {'anna': 100},
          createdBy: 'anna',
          createdAt: created,
        );

    test('a backdated expense is the newest entry of the day it names', () {
      // Entered today but dated yesterday, so it carries midnight; the other
      // two were entered yesterday and carry a time of day.
      final backdated =
          at('picked', DateTime(2026, 3, 4), DateTime(2026, 3, 5, 9));
      final morning =
          at('morning', DateTime(2026, 3, 4, 8), DateTime(2026, 3, 4, 8));
      final evening =
          at('evening', DateTime(2026, 3, 4, 19), DateTime(2026, 3, 4, 19));

      final sorted = sortMoneyEntriesForDisplay([morning, evening, backdated]);
      expect(sorted.map((e) => e.id), ['picked', 'evening', 'morning']);
    });

    test('days stay in order regardless of time of day', () {
      final today = at('today', DateTime(2026, 3, 5), DateTime(2026, 3, 5));
      final yesterdayLate =
          at('yesterday', DateTime(2026, 3, 4, 23, 59), DateTime(2026, 3, 4));
      final sorted = sortMoneyEntriesForDisplay([yesterdayLate, today]);
      expect(sorted.map((e) => e.id), ['today', 'yesterday']);
    });

    test('an unsaved local write sorts to the top of its day', () {
      final saved = at('saved', DateTime(2026, 3, 5), DateTime(2026, 3, 5, 10));
      final pending = at('pending', DateTime(2026, 3, 5), null);
      final sorted = sortMoneyEntriesForDisplay([saved, pending]);
      expect(sorted.first.id, 'pending');
    });

    test('is deterministic when everything ties', () {
      final a = at('a', DateTime(2026, 3, 5), DateTime(2026, 3, 5));
      final b = at('b', DateTime(2026, 3, 5), DateTime(2026, 3, 5));
      expect(sortMoneyEntriesForDisplay([a, b]).map((e) => e.id), ['b', 'a']);
      expect(sortMoneyEntriesForDisplay([b, a]).map((e) => e.id), ['b', 'a']);
    });
  });

  group('buildLedger', () {
    test('a single expense leaves the payer up by the others shares', () {
      final ledger = buildLedger([
        _expense(
          id: 'e1',
          description: 'Groceries',
          amount: 3000,
          paidBy: {'anna': 3000},
          owes: {'anna': 1000, 'ben': 1000, 'cara': 1000},
        ),
      ], _identity);

      expect(ledger.netFor('anna'), 2000);
      expect(ledger.netFor('ben'), -1000);
      expect(ledger.netFor('cara'), -1000);
      expect(ledger.net.values.fold<int>(0, (a, b) => a + b), 0);
    });

    test('a settlement moves the balance back', () {
      final ledger = buildLedger([
        _expense(
          id: 'e1',
          description: 'Dinner',
          amount: 2000,
          paidBy: {'anna': 2000},
          owes: {'anna': 1000, 'ben': 1000},
        ),
        _settlement(id: 's1', from: 'ben', to: 'anna', amount: 1000),
      ], _identity);

      expect(ledger.isSettled, isTrue);
      expect(ledger.netFor('anna'), 0);
      expect(ledger.netFor('ben'), 0);
    });

    test('opposite debts between the same pair cancel', () {
      final ledger = buildLedger([
        _expense(
          id: 'e1',
          description: 'Groceries',
          amount: 2000,
          paidBy: {'anna': 2000},
          owes: {'anna': 1000, 'ben': 1000},
        ),
        _expense(
          id: 'e2',
          description: 'Cinema',
          amount: 600,
          paidBy: {'ben': 600},
          owes: {'anna': 300, 'ben': 300},
        ),
      ], _identity);

      expect(ledger.owes['ben']?['anna'], 700);
      expect(ledger.owes['anna']?['ben'], isNull);
      expect(ledger.netFor('ben'), -700);
    });

    test('debts remember which expenses produced them', () {
      final ledger = buildLedger([
        _expense(
          id: 'e1',
          description: 'Groceries',
          amount: 2000,
          paidBy: {'anna': 2000},
          owes: {'anna': 1000, 'ben': 1000},
        ),
        _expense(
          id: 'e2',
          description: 'Taxi',
          amount: 1000,
          paidBy: {'anna': 1000},
          owes: {'anna': 500, 'ben': 500},
        ),
      ], _identity);

      final sources = ledger.sourcesFor('ben', 'anna');
      expect(sources.length, 2);
      expect(sources.map((s) => s.description).toSet(), {'Groceries', 'Taxi'});
      expect(sources.fold<int>(0, (a, s) => a + s.amount), 1500);
    });

    test('a multi-payer expense still balances', () {
      final ledger = buildLedger([
        _expense(
          id: 'e1',
          description: 'Holiday flat',
          amount: 9000,
          paidBy: {'anna': 6000, 'ben': 3000},
          owes: {'anna': 3000, 'ben': 3000, 'cara': 3000},
        ),
      ], _identity);

      expect(ledger.netFor('anna'), 3000);
      expect(ledger.netFor('ben'), 0);
      expect(ledger.netFor('cara'), -3000);
    });

    test('entries that do not add up are excluded and reported', () {
      final broken = MoneyEntry(
        id: 'bad',
        type: MoneyEntryType.expense,
        description: 'Broken',
        amount: 1000,
        currency: 'EUR',
        date: DateTime(2026, 1, 1),
        paidBy: {'anna': 1000},
        splitMode: SplitMode.equal,
        splitInput: {'anna': 1, 'ben': 1},
        owes: {'anna': 400, 'ben': 400}, // sums to 800, not 1000
        createdBy: 'anna',
      );

      final ledger = buildLedger([broken], _identity);
      expect(ledger.invalid.single.id, 'bad');
      expect(ledger.net, isEmpty);
    });

    test('claiming a placeholder merges its history into the member', () {
      final entries = [
        _expense(
          id: 'e1',
          description: 'Groceries',
          amount: 2000,
          paidBy: {'anna': 2000},
          owes: {'anna': 1000, 'ghost1': 1000},
        ),
      ];

      final unclaimed = MoneyDirectory(
        myUid: 'anna',
        memberUids: const ['anna'],
        people: const [
          MoneyPerson(id: 'ghost1', name: 'Ben', createdBy: 'anna'),
        ],
        usernames: const {},
      );
      final before = buildLedger(entries, unclaimed.resolve);
      expect(before.netFor('ghost1'), -1000);
      expect(before.netFor('ben'), 0);

      final claimed = MoneyDirectory(
        myUid: 'anna',
        memberUids: const ['anna', 'ben'],
        people: const [
          MoneyPerson(
              id: 'ghost1', name: 'Ben', createdBy: 'anna', claimedBy: 'ben'),
        ],
        usernames: const {'ben': 'Ben'},
      );
      final after = buildLedger(entries, claimed.resolve);
      expect(after.netFor('ben'), -1000);
      expect(after.netFor('ghost1'), 0);
      // Nothing in the stored entry changed.
      expect(entries.single.owes.containsKey('ghost1'), isTrue);
    });

    test('two placeholders claimed by one member merge together', () {
      final entries = [
        _expense(
          id: 'e1',
          description: 'A',
          amount: 1000,
          paidBy: {'anna': 1000},
          owes: {'anna': 500, 'g1': 500},
        ),
        _expense(
          id: 'e2',
          description: 'B',
          amount: 1000,
          paidBy: {'anna': 1000},
          owes: {'anna': 500, 'g2': 500},
        ),
      ];
      final directory = MoneyDirectory(
        myUid: 'anna',
        memberUids: const ['anna', 'ben'],
        people: const [
          MoneyPerson(id: 'g1', name: 'Ben', createdBy: 'anna', claimedBy: 'ben'),
          MoneyPerson(id: 'g2', name: 'Benny', createdBy: 'anna', claimedBy: 'ben'),
        ],
        usernames: const {'ben': 'Ben'},
      );
      final ledger = buildLedger(entries, directory.resolve);
      expect(ledger.netFor('ben'), -1000);
    });
  });

  group('expenseTotalsFor', () {
    test('adds up what you put in and what you consumed', () {
      final totals = expenseTotalsFor([
        _expense(
          id: 'e1',
          description: 'Groceries',
          amount: 3000,
          paidBy: {'anna': 3000},
          owes: {'anna': 1000, 'ben': 1000, 'cara': 1000},
        ),
        _expense(
          id: 'e2',
          description: 'Cinema',
          amount: 900,
          paidBy: {'ben': 900},
          owes: {'anna': 300, 'ben': 300, 'cara': 300},
        ),
      ], 'anna', _identity);

      expect(totals.paid, 3000);
      expect(totals.share, 1300);
      // The difference is the balance the rest of the screen shows.
      expect(totals.paid - totals.share, 1700);
    });

    test('settling up is not spending', () {
      final entries = [
        _expense(
          id: 'e1',
          description: 'Dinner',
          amount: 2000,
          paidBy: {'anna': 2000},
          owes: {'anna': 1000, 'ben': 1000},
        ),
        _settlement(id: 's1', from: 'ben', to: 'anna', amount: 1000),
      ];
      final anna = expenseTotalsFor(entries, 'anna', _identity);
      final ben = expenseTotalsFor(entries, 'ben', _identity);

      // Anna being paid back does not mean she spent or was owed more.
      expect(anna.paid, 2000);
      expect(anna.share, 1000);
      expect(ben.paid, 0);
      expect(ben.share, 1000);
    });

    test('a claimed placeholder counts towards the member', () {
      final entries = [
        _expense(
          id: 'e1',
          description: 'Taxi',
          amount: 1000,
          paidBy: {'ghost1': 1000},
          owes: {'anna': 500, 'ghost1': 500},
        ),
      ];
      final directory = MoneyDirectory(
        myUid: 'anna',
        memberUids: const ['anna', 'ben'],
        people: const [
          MoneyPerson(id: 'ghost1', name: 'Ben', createdBy: 'anna', claimedBy: 'ben'),
        ],
        usernames: const {},
      );
      final ben = expenseTotalsFor(entries, 'ben', directory.resolve);
      expect(ben.paid, 1000);
      expect(ben.share, 500);
    });

    test('an entry that does not add up is left out', () {
      final broken = MoneyEntry(
        id: 'bad',
        type: MoneyEntryType.expense,
        description: 'Broken',
        amount: 1000,
        currency: 'EUR',
        date: DateTime(2026, 1, 1),
        paidBy: {'anna': 1000},
        splitMode: SplitMode.equal,
        splitInput: const {'anna': 1},
        owes: const {'anna': 400},
        createdBy: 'anna',
      );
      final totals = expenseTotalsFor([broken], 'anna', _identity);
      expect(totals.paid, 0);
      expect(totals.share, 0);
    });
  });

  group('MoneyDirectory', () {
    test('selectable hides archived and already claimed placeholders', () {
      final directory = MoneyDirectory(
        myUid: 'anna',
        memberUids: const ['anna', 'ben'],
        people: const [
          MoneyPerson(id: 'g1', name: 'Cara', createdBy: 'anna'),
          MoneyPerson(id: 'g2', name: 'Old', createdBy: 'anna', archived: true),
          MoneyPerson(id: 'g3', name: 'Ben', createdBy: 'anna', claimedBy: 'ben'),
        ],
        usernames: const {'ben': 'Ben'},
      );
      expect(directory.selectable, ['anna', 'ben', 'g1']);
      expect(directory.claimable.map((p) => p.id), ['g1']);
    });

    test('resolve is a single hop', () {
      final directory = MoneyDirectory(
        myUid: 'anna',
        memberUids: const ['anna', 'ben'],
        people: const [
          MoneyPerson(id: 'g1', name: 'Ben', createdBy: 'anna', claimedBy: 'ben'),
        ],
        usernames: const {},
      );
      expect(directory.resolve('g1'), 'ben');
      expect(directory.resolve('ben'), 'ben');
      expect(directory.resolve('unknown'), 'unknown');
    });
  });

  group('MoneyDirectory.selectable', () {
    test('leaves out hidden members and archived or claimed placeholders', () {
      final directory = MoneyDirectory(
        myUid: 'anna',
        memberUids: const ['anna', 'ben', 'cleo'],
        hiddenMembers: const {'ben'},
        people: const [
          MoneyPerson(id: 'g1', name: 'Dora', createdBy: 'anna'),
          MoneyPerson(id: 'g2', name: 'Eve', createdBy: 'anna', archived: true),
          MoneyPerson(id: 'g3', name: 'Cleo', createdBy: 'anna', claimedBy: 'cleo'),
        ],
        usernames: const {},
      );
      expect(directory.selectable, ['anna', 'cleo', 'g1']);
      expect(directory.isHidden('ben'), isTrue);
      // Hiding is not leaving: Ben is still a member, not a former one.
      expect(directory.isFormer('ben'), isFalse);
    });
  });
}
