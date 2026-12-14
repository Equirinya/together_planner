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

  /// [qty] of [unitId] in the unit it is shown in, rounded as it is shown:
  /// 1200 g as (1.2, kg), 0.5 kg as (500, g). Grams and millilitres from 1000
  /// up become kg and l, kg and l under 1 become g and ml; grams and
  /// millilitres from 10 up are whole numbers, everything else has at most two
  /// decimals. Editors start from this, so they open on what the list shows.
  (num, String?) shown(num qty, String? unitId) {
    num amount = qty;
    var id = unitId;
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
      amount = amount >= 10 ? amount.round() : _round2(amount);
      if (amount >= 1000 && big != null) {
        amount = amount / 1000;
        id = big.id;
      }
    }
    return (_round2(amount), id);
  }

  static num _round2(num v) => (v * 100).round() / 100;

  /// [qty] of [unitId] one +/– tap up ([direction] 1) or down (-1), returned
  /// as [shown] returns it. Grams and millilitres step on round numbers that
  /// grow with the amount (37 g goes to 40 g or 35 g), kg and l by a quarter;
  /// 950 g goes up to 1 kg and 1 kg down to 750 g. Other units step by their
  /// own increment. Never below zero.
  (num, String?) step(num qty, String? unitId, int direction) {
    final (amount, id) = shown(qty, unitId);
    // Going down, the step of the range just below, so up and down retrace
    // each other: 200 g goes up to 225 g but down to 190 g.
    final a = direction < 0 ? amount - 0.001 : amount;
    num? size;
    for (final (smallWord, bigWord) in _metric) {
      if (id == null) break;
      if (id == matchWord(smallWord)?.id) {
        size = a < 10 ? 1 : a < 50 ? 5 : a < 200 ? 10 : a < 500 ? 25 : 50;
      } else if (id == matchWord(bigWord)?.id) {
        size = a < 5 ? 0.25 : 0.5;
      }
    }
    final num next;
    if (size == null) {
      next = amount + direction * increment(id);
    } else {
      // Onto the next round number, not just one step further: 37 g + 5 is 40 g.
      next = direction > 0
          ? ((amount / size).floor() + 1) * size
          : ((amount / size).ceil() - 1) * size;
    }
    return shown(next < 0 ? 0 : next, id);
  }

  /// An amount with its unit as people read it: "1,2 kg" for 1200 g (see
  /// [shown]), with a decimal comma except in English.
  String format(num qty, String? unitId, String lang) {
    var (amount, id) = shown(qty, unitId);
    String? label;
    // Without a stored kg or l unit, big amounts still read as kg or l.
    for (final (smallWord, bigWord) in _metric) {
      if (amount >= 1000 && id != null && id == matchWord(smallWord)?.id) {
        amount = _round2(amount / 1000);
        label = bigWord;
      }
    }
    var number = amount == amount.roundToDouble() ? amount.toInt().toString() : amount.toString();
    if (lang != 'en') number = number.replaceAll('.', ',');
    return '$number ${label ?? display(id, lang, amount)}';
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
          // Rounded to a thousandth, so 1.15 kg is 1150 g and not 1150.0000000000002.
          value = (value * 1000000).round() / 1000;
        }
      }
      out[id] = (out[id] ?? 0) + value;
    });
    return out;
  }

  /// A stored `quantity` map ({unitId: amount}) as amounts in g and ml (see
  /// [inSmallUnits]), dropping empty and non-positive entries. Every list
  /// amount is read through this, so an old item stored as {kg: 4} and one
  /// that collected {kg: 4, g: 500} both come out in one unit.
  Map<String, num> readAmounts(Object? quantity) {
    final raw = <String, num>{};
    if (quantity is Map) {
      quantity.forEach((k, v) {
        if (v is num && v > 0) raw[k.toString()] = v;
      });
    }
    return _rounded(inSmallUnits(raw));
  }

  /// [a] plus [b], in g and ml: {kg: 4} plus {g: 500} is {g: 4500}. Units that
  /// can't be converted (2 pcs and 200 g) are kept side by side.
  Map<String, num> addAmounts(Object? a, Object? b) {
    final out = readAmounts(a);
    readAmounts(b).forEach((k, v) => out[k] = (out[k] ?? 0) + v);
    return _rounded(out);
  }

  /// [from] minus [amount], in g and ml. A unit that drops to zero or below
  /// is removed; a unit [from] doesn't have is ignored.
  Map<String, num> subtractAmounts(Object? from, Object? amount) {
    final out = readAmounts(from);
    readAmounts(amount).forEach((k, v) {
      if (!out.containsKey(k)) return;
      final left = out[k]! - v;
      if (left > 0.0005) {
        out[k] = left;
      } else {
        out.remove(k);
      }
    });
    return _rounded(out);
  }

  /// To a thousandth, so 0.1 + 0.2 is stored as 0.3.
  static Map<String, num> _rounded(Map<String, num> m) =>
      m.map((k, v) => MapEntry(k, (v * 1000).round() / 1000));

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
