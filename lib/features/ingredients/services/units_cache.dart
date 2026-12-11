import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import 'package:couple_planner/features/ingredients/models/ingredients.dart';
import 'package:couple_planner/core/firebase.dart';

// =============================================================================
// Unit cache (snapshot listener serves the offline cache first → instant)
// =============================================================================

/// The everyday units, in the order a picker offers them. Each is found by
/// any of its words (English or German, name or synonym), so this works
/// whatever ids the unit documents have.
const _commonUnits = [
  ['pcs', 'stk', 'stück', 'piece'],
  ['g', 'gram', 'gramm'],
  ['kg', 'kilogram', 'kilogramm'],
  ['ml', 'milliliter'],
  ['l', 'liter', 'litre'],
  ['tbsp', 'el', 'esslöffel', 'tablespoon'],
  ['tsp', 'tl', 'teelöffel', 'teaspoon'],
  ['pinch', 'prise'],
  ['pack', 'pck', 'packung', 'päckchen'],
  ['can', 'dose'],
  ['bunch', 'bund'],
  ['clove', 'zehe'],
  ['slice', 'scheibe'],
  ['cup', 'tasse'],
  ['jar', 'glas'],
  ['bottle', 'flasche'],
];

/// Metric units that switch to the bigger one from 1000 up: (small, big).
const _metric = [('g', 'kg'), ('ml', 'l')];

class UnitsCache {
  UnitsCache._();
  static final UnitsCache instance = UnitsCache._();

  final Map<String, UnitModel> _units = {};
  bool _loaded = false;
  StreamSubscription? _sub;

  Future<void> ensureLoaded() async {
    if (_loaded) return;
    _loaded = true;
    _sub ??= firestore
        .collection('units')
        .snapshots()
        .listen(_apply, onError: (Object e) => debugPrint('Units cache listener error: $e'));
  }

  void _apply(QuerySnapshot snap) {
    for (final d in snap.docs) {
      final data = d.data()! as Map<String, dynamic>;
      _units[d.id] = UnitModel(
        d.id,
        Map<String, dynamic>.from(data['name'] ?? const {}),
        Map<String, dynamic>.from(data['synonyms'] ?? const {}),
        // Fall back to 1 if the field is absent or null
        (data['defaultIncrement'] as num?) ?? 1,
      );
    }
  }

  /// Lets tests fill the cache without Firestore.
  @visibleForTesting
  void putForTest(UnitModel unit) => _units[unit.id] = unit;

  UnitModel? byId(String? id) => id == null ? null : _units[id];
  List<UnitModel> get all => _units.values.toList();

  /// The units for a picker: the everyday ones in [_commonUnits] order, then
  /// everything else alphabetically in [lang]. The units collection grows
  /// whenever a new unit word is resolved, so it holds both kinds.
  ({List<UnitModel> common, List<UnitModel> other}) forPicker(String lang) {
    final common = <UnitModel>[];
    for (final words in _commonUnits) {
      // The earliest word wins, so "g" beats a duplicate unit called "Gramm".
      final match = words
          .map((w) => _units.values.where((u) => !common.contains(u) && u.matches(w)).firstOrNull)
          .nonNulls
          .firstOrNull;
      if (match != null) common.add(match);
    }
    final other = _units.values.where((u) => !common.contains(u)).toList()
      ..sort((a, b) => a.display(lang, 1).toLowerCase().compareTo(b.display(lang, 1).toLowerCase()));
    return (common: common, other: other);
  }

  UnitModel? matchWord(String word) {
    for (final u in _units.values) {
      if (u.matches(word)) return u;
    }
    return null;
  }

  /// An amount with its unit as people read it: "1,2 kg" for 1200 g. Grams and
  /// millilitres from 1000 up show as kg and l, and kg and l under 1 as g and
  /// ml. Grams and millilitres from 10 up are whole numbers, everything else
  /// has at most two decimals, with a decimal comma except in English.
  String format(num qty, String? unitId, String lang) {
    num amount = qty;
    var id = unitId;
    var label = '';
    num round2(num v) => (v * 100).round() / 100;
    for (final (smallWord, bigWord) in _metric) {
      final small = matchWord(smallWord);
      if (small == null) continue;
      final big = matchWord(bigWord);
      if (big != null && id == big.id) {
        amount *= 1000;
        id = small.id;
      }
      if (id != small.id) continue;
      // Rounded first, so 999.999 g counts as the 1 kg it is shown as.
      amount = amount >= 10 ? amount.round() : round2(amount);
      if (amount >= 1000) {
        amount = round2(amount / 1000);
        id = big?.id;
        label = big?.display(lang, amount) ?? bigWord;
      }
    }
    amount = round2(amount);
    var number = amount == amount.roundToDouble() ? amount.toInt().toString() : amount.toString();
    if (lang != 'en') number = number.replaceAll('.', ',');
    return '$number ${label.isNotEmpty ? label : display(id, lang, amount)}';
  }

  /// [quantity] with kg and l turned into g and ml, so amounts from different
  /// recipes add up in one unit ("1,2 kg" and "500 g" make "1,7 kg").
  Map<String, num> inSmallUnits(Map<String, num> quantity) {
    final out = <String, num>{};
    quantity.forEach((unitId, amount) {
      var id = unitId;
      var value = amount;
      for (final (smallWord, bigWord) in _metric) {
        final small = matchWord(smallWord);
        if (small != null && id == matchWord(bigWord)?.id) {
          id = small.id;
          value *= 1000;
        }
      }
      out[id] = (out[id] ?? 0) + value;
    });
    return out;
  }

  /// Formats [count] with the correct singular/plural name for [unitId].
  /// Falls back to [kDefaultUnitId] then to the raw id string.
  String display(String? unitId, String lang, num count) =>
      (byId(unitId) ?? byId(kDefaultUnitId))?.display(lang, count) ??
          (unitId ?? kDefaultUnitId);

  /// Returns the step size for +/– controls for [unitId].
  /// Falls back to 1 if the unit is unknown or has no defaultIncrement set.
  num increment(String? unitId) => byId(unitId)?.defaultIncrement ?? 1;

  void dispose() {
    _sub?.cancel();
    _sub = null;
    _loaded = false;
    _units.clear();
  }
}
