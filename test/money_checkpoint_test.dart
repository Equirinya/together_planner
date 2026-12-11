import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:couple_planner/core/firebase.dart';
import 'package:couple_planner/features/money/services/money_repository.dart';

// The settled checkpoint says "everything up to here adds up to zero", and
// the app stops loading what lies behind it. These check that it only moves
// over a past that really is settled, and goes away whenever that past changes.
void main() {
  late FakeFirebaseFirestore db;
  late MoneyRepository repo;

  final hourAgo = DateTime.now().subtract(const Duration(hours: 1));
  // Sub-millisecond precision, as server timestamps have: a DateTime on the
  // web would lose it.
  final newest = Timestamp(hourAgo.millisecondsSinceEpoch ~/ 1000, 123456789);
  final older = Timestamp(newest.seconds - 60, 0);

  Map<String, dynamic> entry(Timestamp createdAt, {String paidBy = 'u1', String owes = 'u2', int amount = 1000}) => {
        'type': 'expense',
        'description': 'Food',
        'amount': amount,
        'currency': 'EUR',
        'date': createdAt,
        'paidBy': {paidBy: amount},
        'splitMode': 'exact',
        'splitInput': {owes: amount},
        'owes': {owes: amount},
        'createdAt': createdAt,
        'createdBy': 'u1',
      };

  Future<Timestamp?> checkpoint() async => MoneyRepository.settledAtOf((await repo.groupRef.get()).data());

  setUp(() async {
    db = FakeFirebaseFirestore();
    firestore = db;
    auth = MockFirebaseAuth(signedIn: true, mockUser: MockUser(uid: 'u1'));
    repo = MoneyRepository('g');
    await repo.groupRef.set({'name': 'G'});
    // u1 pays 10 for u2, then u2 pays it back: settled.
    await repo.entriesRef.doc('a').set(entry(older));
    await repo.entriesRef.doc('b').set(entry(newest, paidBy: 'u2', owes: 'u1'));
  });

  group('moving the checkpoint', () {
    test('moves to the exact time of the newest entry once everyone is even', () async {
      await repo.moveCheckpointIfSettled(from: null, entryIds: ['a', 'b'], personIds: []);
      expect(await checkpoint(), newest);
    });

    test('stays put when the balances are not even', () async {
      await repo.entriesRef.doc('b').update({'amount': 400, 'paidBy': {'u2': 400}, 'owes': {'u1': 400}});
      await repo.moveCheckpointIfSettled(from: null, entryIds: ['a', 'b'], personIds: []);
      expect(await checkpoint(), isNull);
    });

    test('stays put when an entry the page saw has been deleted since', () async {
      await repo.entriesRef.doc('b').delete();
      await repo.moveCheckpointIfSettled(from: null, entryIds: ['a', 'b'], personIds: []);
      expect(await checkpoint(), isNull);
    });

    test('stays put when someone else moved it since the entries were loaded', () async {
      final elsewhere = Timestamp(older.seconds - 600, 0);
      await repo.groupRef.update({MoneyRepository.moneySettledAtField: elsewhere});
      await repo.moveCheckpointIfSettled(from: null, entryIds: ['a', 'b'], personIds: []);
      expect(await checkpoint(), elsewhere);
    });

    test('stays put while the newest entry is only minutes old', () async {
      final recent = Timestamp.fromDate(DateTime.now().subtract(const Duration(minutes: 2)));
      await repo.entriesRef.doc('b').update({'createdAt': recent});
      await repo.moveCheckpointIfSettled(from: null, entryIds: ['a', 'b'], personIds: []);
      expect(await checkpoint(), isNull);
    });

    test('counts a claimed placeholder as the member who claimed it', () async {
      // u1 pays for placeholder p, and u2 pays u1 back: even only once p is u2.
      await repo.entriesRef.doc('a').set(entry(older, owes: 'p'));
      await repo.peopleRef.doc('p').set({'name': 'P', 'claimedBy': 'u2'});
      await repo.moveCheckpointIfSettled(from: null, entryIds: ['a', 'b'], personIds: ['p']);
      expect(await checkpoint(), newest);
    });

    test('stays put once that claim is released', () async {
      await repo.entriesRef.doc('a').set(entry(older, owes: 'p'));
      await repo.peopleRef.doc('p').set({'name': 'P', 'claimedBy': null});
      await repo.moveCheckpointIfSettled(from: null, entryIds: ['a', 'b'], personIds: ['p']);
      expect(await checkpoint(), isNull);
    });
  });

  group('changing the settled past', () {
    setUp(() => repo.groupRef.update({MoneyRepository.moneySettledAtField: newest}));

    test('deleting an entry inside it clears the checkpoint', () async {
      final a = MoneyRepository.entryFromDoc(await repo.entriesRef.doc('a').get());
      await repo.deleteEntry(a);
      expect(await checkpoint(), isNull);
    });

    test('the entry exactly at the checkpoint counts as inside', () async {
      final b = MoneyRepository.entryFromDoc(await repo.entriesRef.doc('b').get());
      await repo.deleteEntry(b);
      expect(await checkpoint(), isNull);
    });

    test('deleting an entry after it keeps the checkpoint', () async {
      await repo.entriesRef.doc('c').set(entry(Timestamp.now()));
      final c = MoneyRepository.entryFromDoc(await repo.entriesRef.doc('c').get());
      await repo.deleteEntry(c);
      expect(await checkpoint(), newest);
    });

    test('editing goes by the checkpoint as it is now, not as the page saw it', () async {
      // The page was opened before anyone settled up; the checkpoint moved
      // over the entry while it was open.
      final a = MoneyRepository.entryFromDoc(await repo.entriesRef.doc('a').get());
      await repo.saveExpense(
        entryId: 'a',
        isNew: false,
        description: 'Food',
        amount: 2000,
        currency: 'EUR',
        date: a.date,
        paidBy: {'u1': 2000},
        splitMode: a.splitMode,
        splitInput: {'u2': 2000},
        owes: {'u2': 2000},
        previous: a,
      );
      expect(await checkpoint(), isNull);
    });
  });
}
