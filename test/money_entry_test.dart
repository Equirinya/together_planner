import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:couple_planner/features/ai/ai_errors.dart';
import 'package:couple_planner/features/money/models/money_entry.dart';
import 'package:couple_planner/features/money/models/split_mode.dart';

MoneyEntry entry({
  MoneyEntryType type = MoneyEntryType.expense,
  int amount = 1000,
  Map<String, int> paidBy = const {'a': 1000},
  Map<String, int> owes = const {'a': 500, 'b': 500},
}) =>
    MoneyEntry(
      id: 'e1',
      type: type,
      description: 'Dinner',
      amount: amount,
      currency: 'EUR',
      date: DateTime(2026, 1, 1),
      paidBy: paidBy,
      splitMode: SplitMode.equal,
      splitInput: const {'a': 1, 'b': 1},
      owes: owes,
      createdBy: 'a',
      category: 'food',
      imagePath: 'img.jpg',
    );

void main() {
  group('MoneyEntry', () {
    test('netFor is what someone put in minus what they used', () {
      final e = entry();
      expect(e.netFor('a'), 500);
      expect(e.netFor('b'), -500);
      expect(e.netFor('c'), 0);
      expect(e.people, {'a', 'b'});
    });

    test('isValid needs both sides to add up to the amount', () {
      expect(entry().isValid, isTrue);
      expect(entry(owes: {'a': 500, 'b': 400}).isValid, isFalse);
      expect(entry(paidBy: {'a': 1200, 'b': -200}).isValid, isFalse);
      expect(entry(amount: 0, paidBy: {}, owes: {}).isValid, isFalse);
    });

    test('a settlement knows who paid whom', () {
      final s = entry(type: MoneyEntryType.settlement, paidBy: {'b': 1000}, owes: {'a': 1000});
      expect(s.settlementFrom, 'b');
      expect(s.settlementTo, 'a');
      expect(entry().settlementFrom, isNull);
    });

    test('copyWith can clear the category and image', () {
      final e = entry().copyWith(description: 'Lunch', clearCategory: true, clearImage: true);
      expect(e.description, 'Lunch');
      expect(e.category, isNull);
      expect(e.imagePath, isNull);
      expect(e.amount, 1000);
    });

    test('moneyDayOf drops the time of day', () {
      expect(moneyDayOf(DateTime(2026, 4, 2, 23, 59)), DateTime(2026, 4, 2));
    });
  });

  group('edit history', () {
    // Added as "Lunch" for 8,00, then renamed and repriced, then repriced again.
    final edited = MoneyEntry(
      id: 'e1',
      type: MoneyEntryType.expense,
      description: 'Dinner',
      amount: 1200,
      currency: 'EUR',
      date: DateTime(2026, 1, 1),
      paidBy: const {'a': 1200},
      splitMode: SplitMode.equal,
      splitInput: const {'a': 1, 'b': 1},
      owes: const {'a': 600, 'b': 600},
      createdBy: 'a',
      edits: [
        MoneyEdit(at: DateTime(2026, 1, 2), by: 'a', before: const {'description': 'Lunch', 'amount': 800}),
        MoneyEdit(at: DateTime(2026, 1, 3), by: 'b', before: const {'amount': 1000}),
      ],
    );

    test('an edit shows what the next edit found', () {
      expect(edited.valueAfterEdit(0, 'amount'), 1000);
      expect(edited.valueAfterEdit(0, 'description'), 'Dinner');
    });

    test('the last edit shows the current value', () {
      expect(edited.valueAfterEdit(1, 'amount'), 1200);
      expect(edited.valueAfterEdit(1, 'owes'), {'a': 600, 'b': 600});
    });

    test('copyWith keeps the history', () {
      expect(edited.copyWith(description: 'x').edits, hasLength(2));
    });
  });

  group('stored keys', () {
    test('unknown keys fall back to an equal expense', () {
      expect(MoneyEntryType.fromKey('settlement'), MoneyEntryType.settlement);
      expect(MoneyEntryType.fromKey(null), MoneyEntryType.expense);
      expect(SplitMode.fromKey('percent'), SplitMode.percent);
      expect(SplitMode.fromKey('bogus'), SplitMode.equal);
    });

    test('every split mode reads back from its own key', () {
      for (final mode in SplitMode.values) {
        expect(SplitMode.fromKey(mode.key), mode);
      }
      expect(SplitMode.selectable, isNot(contains(SplitMode.settlement)));
    });
  });

  group('aiLimitMessage', () {
    test('explains the two entitlement errors and nothing else', () {
      expect(aiLimitMessage(FirebaseFunctionsException(message: '', code: 'resource-exhausted')),
          contains('AI generations'));
      expect(aiLimitMessage(FirebaseFunctionsException(message: '', code: 'permission-denied')),
          contains('plan'));
      expect(aiLimitMessage(FirebaseFunctionsException(message: '', code: 'internal')), isNull);
      expect(aiLimitMessage(Exception('offline')), isNull);
    });
  });
}
