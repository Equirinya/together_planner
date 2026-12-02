import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';

import 'package:couple_planner/features/money/models/money_entry.dart';
import 'package:couple_planner/features/money/models/money_person.dart';
import 'package:couple_planner/features/money/models/split_mode.dart';

/// Firestore access for one group's money feature. Everything that knows about
/// documents lives here; the models, the balance engine and the settlement
/// solver stay plain Dart so they can be unit-tested without Firebase.
class MoneyRepository {
  MoneyRepository(this.groupId);

  final String groupId;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  String get uid => FirebaseAuth.instance.currentUser?.uid ?? '';

  DocumentReference<Map<String, dynamic>> get groupRef =>
      _db.collection('groups').doc(groupId);

  CollectionReference<Map<String, dynamic>> get entriesRef =>
      groupRef.collection('money_entries');

  CollectionReference<Map<String, dynamic>> get peopleRef =>
      groupRef.collection('money_people');

  // ── reads ─────────────────────────────────────────────────────────────────

  /// The entries added after [settledAt] (all of them when null). Everything
  /// before a settled checkpoint adds up to zero for everyone, so balances
  /// never need it. `fromCache` says whether the server has confirmed the list.
  Stream<({List<MoneyEntry> entries, bool fromCache})> watchEntries({DateTime? settledAt}) {
    var query = entriesRef.orderBy('createdAt', descending: true);
    if (settledAt != null) query = query.endBefore([Timestamp.fromDate(settledAt)]);
    return query.snapshots().map((snap) => (
          entries: sortMoneyEntriesForDisplay(snap.docs.map(entryFromDoc).toList()),
          fromCache: snap.metadata.isFromCache,
        ));
  }

  /// The entries up to and including a settled checkpoint, for the history.
  Future<List<MoneyEntry>> loadSettledEntries(DateTime settledAt) async {
    final snap = await entriesRef
        .orderBy('createdAt', descending: true)
        .startAt([Timestamp.fromDate(settledAt)])
        .get();
    return sortMoneyEntriesForDisplay(snap.docs.map(entryFromDoc).toList());
  }

  Stream<List<MoneyPerson>> watchPeople() => peopleRef
      .snapshots()
      .map((snap) => snap.docs.map(personFromDoc).toList());

  Stream<DocumentSnapshot<Map<String, dynamic>>> watchGroup() =>
      groupRef.snapshots();

  Stream<Set<String>> watchHiddenMembers() =>
      watchGroup().map((doc) => hiddenMembersOf(doc.data()));

  Stream<QuerySnapshot<Map<String, dynamic>>> watchMembers() =>
      groupRef.collection('members').snapshots();

  /// Display names for [uids], read from the public profile collection.
  Future<Map<String, String>> loadUsernames(Iterable<String> uids) async {
    final out = <String, String>{};
    await Future.wait(uids.map((id) async {
      try {
        final doc = await _db.collection('users_public').doc(id).get();
        final name = doc.data()?['username'];
        if (name is String && name.isNotEmpty) out[id] = name;
      } catch (_) {
        // A missing or unreadable profile just falls back to "Someone".
      }
    }));
    return out;
  }

  // ── writes: entries ───────────────────────────────────────────────────────

  /// Reserves an id up front so a receipt photo can be uploaded to its final
  /// Storage path before the document itself exists.
  String newEntryId() => entriesRef.doc().id;

  Future<void> saveExpense({
    required String entryId,
    required bool isNew,
    required String description,
    required int amount,
    required String currency,
    required DateTime date,
    required Map<String, int> paidBy,
    required SplitMode splitMode,
    required Map<String, num> splitInput,
    required Map<String, int> owes,
    String? category,
    String? note,
    String? imagePath,
    MoneyEntry? previous,
    DateTime? settledAt,
  }) async {
    final data = <String, dynamic>{
      'type': MoneyEntryType.expense.key,
      'description': description,
      'amount': amount,
      'currency': currency,
      'date': Timestamp.fromDate(moneyDayOf(date)),
      'paidBy': paidBy,
      'splitMode': splitMode.key,
      'splitInput': splitInput.map((k, v) => MapEntry(k, v)),
      'owes': owes,
      if (category != null && category.isNotEmpty) 'category': category,
      if (note != null && note.trim().isNotEmpty) 'note': note.trim(),
      if (imagePath != null && imagePath.isNotEmpty) 'image': imagePath,
    };

    if (isNew) {
      data['createdAt'] = FieldValue.serverTimestamp();
      data['createdBy'] = uid;
      await entriesRef.doc(entryId).set(data);
    } else {
      data['updatedAt'] = FieldValue.serverTimestamp();
      data['updatedBy'] = uid;
      // Fields the user cleared have to be removed explicitly, since a `set`
      // with merge would leave the old value behind.
      if (category == null || category.isEmpty) {
        data['category'] = FieldValue.delete();
      }
      if (note == null || note.trim().isEmpty) data['note'] = FieldValue.delete();
      if (imagePath == null || imagePath.isEmpty) {
        data['image'] = FieldValue.delete();
      }
      // The edit history keeps what each changed field held before.
      if (previous != null) {
        final before = <String, Object?>{
          if (previous.description != description) 'description': previous.description,
          if (previous.amount != amount) 'amount': previous.amount,
          if (moneyDayOf(previous.date) != moneyDayOf(date)) 'date': Timestamp.fromDate(previous.date),
          if ((previous.category ?? '') != (category ?? '')) 'category': previous.category,
          if ((previous.note ?? '').trim() != (note ?? '').trim()) 'note': previous.note,
          if ((previous.imagePath ?? '') != (imagePath ?? '')) 'image': previous.imagePath,
          if (!mapEquals(previous.paidBy, paidBy)) 'paidBy': previous.paidBy,
          if (!mapEquals(previous.owes, owes)) 'owes': previous.owes,
        };
        if (before.isNotEmpty) {
          data['edits'] = FieldValue.arrayUnion([
            {'at': Timestamp.now(), 'by': uid, 'before': before},
          ]);
        }
      }
      final batch = _db.batch();
      batch.update(entriesRef.doc(entryId), data);
      if (previous != null && _isBefore(previous, settledAt)) {
        batch.update(groupRef, {moneySettledAtField: null});
      }
      await batch.commit();
    }
  }

  /// Whether [entry] lies inside the settled past. Changing such an entry
  /// changes old balances, so the checkpoint has to go.
  static bool _isBefore(MoneyEntry entry, DateTime? settledAt) {
    final created = entry.createdAt;
    return settledAt != null && created != null && !created.isAfter(settledAt);
  }

  /// Marks everything added up to [at] as settled.
  Future<void> saveSettledCheckpoint(DateTime at) =>
      groupRef.update({moneySettledAtField: Timestamp.fromDate(at)});

  /// Records a payment from one person to another. In the ledger this is just
  /// an entry where [from] put the money in and [to] consumed it, which is why
  /// it needs no separate collection or separate balance arithmetic.
  Future<void> saveSettlement({
    required String from,
    required String to,
    required int amount,
    required String currency,
    required DateTime date,
    String? note,
  }) async {
    await entriesRef.doc(newEntryId()).set({
      'type': MoneyEntryType.settlement.key,
      'description': '',
      'amount': amount,
      'currency': currency,
      'date': Timestamp.fromDate(moneyDayOf(date)),
      'paidBy': {from: amount},
      'splitMode': SplitMode.settlement.key,
      'splitInput': {to: amount},
      'owes': {to: amount},
      if (note != null && note.trim().isNotEmpty) 'note': note.trim(),
      'createdAt': FieldValue.serverTimestamp(),
      'createdBy': uid,
    });
  }

  Future<void> deleteEntry(MoneyEntry entry, {DateTime? settledAt}) async {
    final batch = _db.batch();
    batch.delete(entriesRef.doc(entry.id));
    if (_isBefore(entry, settledAt)) batch.update(groupRef, {moneySettledAtField: null});
    await batch.commit();
    final path = entry.imagePath;
    if (path != null && path.isNotEmpty) {
      try {
        await FirebaseStorage.instance.ref(path).delete();
      } catch (_) {
        // An orphaned image is harmless; a failed delete must not block the
        // document delete the user actually asked for.
      }
    }
  }

  // ── writes: people ────────────────────────────────────────────────────────

  Future<String> addPerson(String name) async {
    final ref = peopleRef.doc();
    await ref.set({
      'name': name.trim(),
      'createdAt': FieldValue.serverTimestamp(),
      'createdBy': uid,
      'archived': false,
    });
    return ref.id;
  }

  Future<void> renamePerson(String personId, String name) =>
      peopleRef.doc(personId).update({'name': name.trim()});

  Future<void> setPersonArchived(String personId, bool archived) =>
      peopleRef.doc(personId).update({'archived': archived});

  /// Links a placeholder to a member. Passing null unlinks it (admins only,
  /// per the security rules).
  ///
  /// Also drops the settled checkpoint: unlinking splits one balance into two,
  /// and the settled past only adds up to zero for the identities it had.
  Future<void> setPersonClaim(String personId, String? memberUid) {
    final batch = _db.batch();
    batch.update(peopleRef.doc(personId), {
      'claimedBy': memberUid,
      'claimedAt': memberUid == null ? null : FieldValue.serverTimestamp(),
    });
    batch.update(groupRef, {moneySettledAtField: null});
    return batch.commit();
  }

  Future<void> deletePerson(String personId) =>
      peopleRef.doc(personId).delete();

  /// Hides a member from money splitting, or brings them back. Stored on the
  /// group doc rather than the member doc, which is server-managed.
  Future<void> setMemberHidden(String memberUid, bool hidden) =>
      groupRef.update({
        moneyHiddenMembersField: hidden
            ? FieldValue.arrayUnion([memberUid])
            : FieldValue.arrayRemove([memberUid]),
      });

  // ── receipts ──────────────────────────────────────────────────────────────

  /// Uploads a receipt photo for [entryId] and returns its Storage path.
  Future<String> uploadReceipt(String entryId, File file) async {
    final ref = FirebaseStorage.instance.ref().child(
        'groups/$groupId/money_entries/$entryId/${DateTime.now().millisecondsSinceEpoch}.jpg');
    await ref.putFile(file, SettableMetadata(contentType: 'image/jpeg'));
    return ref.fullPath;
  }

  // ── document mapping ──────────────────────────────────────────────────────

  static const moneyHiddenMembersField = 'moneyHiddenMembers';
  static const moneySettledAtField = 'moneySettledAt';

  static DateTime? settledAtOf(Map<String, dynamic>? group) => _date(group?[moneySettledAtField]);

  static Set<String> hiddenMembersOf(Map<String, dynamic>? group) {
    final value = group?[moneyHiddenMembersField];
    return value is List ? value.whereType<String>().toSet() : const {};
  }

  static MoneyEntry entryFromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? const <String, dynamic>{};
    return MoneyEntry(
      id: doc.id,
      type: MoneyEntryType.fromKey(data['type'] as String?),
      description: (data['description'] ?? '').toString(),
      amount: _int(data['amount']),
      currency: (data['currency'] ?? 'EUR').toString(),
      date: _date(data['date']) ?? DateTime.now(),
      category: data['category'] as String?,
      note: data['note'] as String?,
      imagePath: data['image'] as String?,
      paidBy: _intMap(data['paidBy']),
      splitMode: SplitMode.fromKey(data['splitMode'] as String?),
      splitInput: _numMap(data['splitInput']),
      owes: _intMap(data['owes']),
      createdAt: _date(data['createdAt']),
      createdBy: (data['createdBy'] ?? '').toString(),
      updatedAt: _date(data['updatedAt']),
      updatedBy: data['updatedBy'] as String?,
      edits: [
        for (final edit in data['edits'] as List? ?? const [])
          if (edit is Map)
            MoneyEdit(
              at: _date(edit['at']) ?? DateTime.now(),
              by: (edit['by'] ?? '').toString(),
              before: {
                for (final field in (edit['before'] as Map? ?? const {}).entries)
                  field.key.toString(): field.value is Timestamp ? (field.value as Timestamp).toDate() : field.value,
              },
            ),
      ],
    );
  }

  static MoneyPerson personFromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? const <String, dynamic>{};
    final claimed = data['claimedBy'];
    return MoneyPerson(
      id: doc.id,
      name: (data['name'] ?? '').toString(),
      createdBy: (data['createdBy'] ?? '').toString(),
      claimedBy: claimed is String && claimed.isNotEmpty ? claimed : null,
      claimedAt: _date(data['claimedAt']),
      createdAt: _date(data['createdAt']),
      archived: data['archived'] == true,
    );
  }

  static int _int(Object? value) =>
      value is int ? value : (value is num ? value.round() : 0);

  static DateTime? _date(Object? value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return null;
  }

  static Map<String, int> _intMap(Object? value) {
    if (value is! Map) return const {};
    final out = <String, int>{};
    value.forEach((key, v) {
      if (v is num) out[key.toString()] = v.round();
    });
    return out;
  }

  static Map<String, num> _numMap(Object? value) {
    if (value is! Map) return const {};
    final out = <String, num>{};
    value.forEach((key, v) {
      if (v is num) out[key.toString()] = v;
    });
    return out;
  }
}
