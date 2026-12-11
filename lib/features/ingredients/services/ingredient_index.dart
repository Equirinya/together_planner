import 'dart:async';

import 'package:flutter/foundation.dart';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';

import 'package:couple_planner/features/ingredients/models/ingredients.dart';
import 'package:couple_planner/features/ingredients/ingredient_parser.dart';
import 'package:couple_planner/core/firebase.dart';

const String _kFunctionsRegion = 'europe-west1';
const String _kResolveFn = 'ingredients-resolveShoppingItem';

// =============================================================================
// Ingredient index — fast, persistent-cache-first lookups
// =============================================================================

/// Smallest string strictly greater than every string with [prefix] — used for
/// Firestore range prefix queries.
String _prefixEnd(String prefix) {
  if (prefix.isEmpty) return prefix;
  final last = prefix.codeUnitAt(prefix.length - 1);
  return '${prefix.substring(0, prefix.length - 1)}${String.fromCharCode(last + 1)}';
}

/// Ingredient lookups built for speed:
///
///  * [match] answers from Firestore's **offline cache** first
///    (`Source.cache`) — practically instant and it survives app restarts,
///  * the same query is then re-run against the server, debounced so only the
///    prefix the user settled on costs a round-trip; listeners are notified
///    only when the result set actually changed,
///  * [refreshAfterUse] pulls the latest version of a just-used ingredient
///    (new synonyms land in the offline cache for free) and re-resolves it
///    when the doc was deleted — locally first, then via the cloud function.
class IngredientIndex extends ChangeNotifier {
  IngredientIndex._();
  static final IngredientIndex instance = IngredientIndex._();

  CollectionReference<Map<String, dynamic>> get _col =>
      firestore.collection('ingredients');

  final Map<String, List<MatchedIngredient>> _results = {}; // key: lang|query
  final Set<String> _serverFresh = {}; // keys already server-confirmed this session
  Timer? _refreshTimer;
  (String key, String text, String lang)? _refreshNext;

  /// Searches ingredients whose name starts with [name] (prefix) or whose
  /// synonyms contain [name] exactly. Names are stored capitalized, synonyms
  /// lowercase — mirrored here. Falls back to English when [lang] isn't English.
  ///
  /// Results are filtered to what is worth offering unprompted: ingredients
  /// flagged `suggest: false` (a fridge, a mixing bowl, dessous — buyable, but
  /// never part of a grocery run) are dropped, *unless* [name] is an exact,
  /// case-insensitive hit on one of their names or synonyms, in which case the
  /// user clearly meant that specific thing. Pass [includeUnsuggested] to get
  /// the unfiltered set.
  ///
  /// The cache always holds the unfiltered results, so the same query can serve
  /// both a prefix search (filtered) and a later exact lookup (not filtered)
  /// without a second round-trip.
  Future<List<MatchedIngredient>> match(
    String name,
    String lang, {
    bool includeUnsuggested = false,
  }) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return const [];
    final key = '$lang|${trimmed.toLowerCase()}';

    final hit = _results[key];
    if (hit != null) {
      _scheduleServerRefresh(key, trimmed, lang);
      return _suggestable(hit, trimmed, includeUnsuggested);
    }

    // Offline cache: instant, no network, empty result if never synced —
    // the server refresh below fills it in and notifies listeners.
    final local = await _query(trimmed, lang, Source.cache);
    _results[key] = local;
    _scheduleServerRefresh(key, trimmed, lang);
    return _suggestable(local, trimmed, includeUnsuggested);
  }

  /// Drops `suggest: false` ingredients that [term] didn't name outright.
  List<MatchedIngredient> _suggestable(
      List<MatchedIngredient> all, String term, bool includeUnsuggested) {
    if (includeUnsuggested) return all;
    if (all.every((m) => m.suggest)) return all; // common case, no copy
    return all.where((m) => m.suggest || m.matchesExactly(term)).toList();
  }

  /// Call after an ingredient was added to a list. Returns the id the item
  /// should end up with (usually unchanged).
  Future<String> refreshAfterUse(String id, String displayName, String lang) async {
    if (id == kPendingIngredient || id == kUnknownIngredient) {
      return resolveByName(displayName, lang);
    }
    try {
      final doc = await _col.doc(id).get(const GetOptions(source: Source.server));
      if (doc.exists) return id; // fresh synonyms are now in the offline cache
    } catch (_) {
      return id; // offline — keep as-is, refreshed on next use
    }
    invalidate(); // cached query results may still contain the deleted doc
    return resolveByName(displayName, lang);
  }

  /// Local match (progressively shorter substrings) → cloud function → unknown.
  ///
  /// Unlike [match] this ranks rather than filters: the item is already on the
  /// list, so linking it to a `suggest: false` ingredient still beats leaving
  /// it unknown (it's what gives the row its icon and category). A suggestible
  /// or exactly-named ingredient always wins though, and a merely-prefixed
  /// `suggest: false` one is only accepted once every shorter candidate has
  /// been tried — so "Kühlschrank" resolves to the fridge, while "Kühl" prefers
  /// anything shoppable it can find first.
  /// With [useFunction] false nothing is asked of the cloud function, and an
  /// unmatched name comes back as [kPendingIngredient].
  Future<String> resolveByName(String displayName, String lang, {bool useFunction = true}) async {
    String? weakFallback;
    for (final cand in subsetCandidates(displayName)) {
      final matches = await match(cand, lang, includeUnsuggested: true);
      if (matches.isEmpty) continue;
      for (final m in matches) {
        if (m.suggest || m.matchesExactly(cand)) return m.id;
      }
      weakFallback ??= matches.first.id;
    }
    if (weakFallback != null) return weakFallback;
    if (!useFunction) return kPendingIngredient;
    try {
      final fromFn = await resolveViaFunction(displayName, lang);
      final id = fromFn.isEmpty ? '' : fromFn.first.ingredientId;
      if (id.isNotEmpty &&
          id != kPendingIngredient &&
          id != kUnknownIngredient) {
        await _cacheResolvedId(id, displayName, lang);
        return id;
      }
    } catch (_) {}
    return kUnknownIngredient;
  }

  /// After a cloud-function resolution, fetches the resolved doc (which also
  /// seeds Firestore's on-disk offline cache) and stores it under the query
  /// key so an identical search later in this session — and after a restart
  /// — hits cache instead of paying for another cloud round-trip.
  Future<void> _cacheResolvedId(
      String id, String displayName, String lang) async {
    try {
      final doc = await _col.doc(id).get();
      final data = doc.data();
      if (data == null) return;
      final key = '$lang|${displayName.trim().toLowerCase()}';
      _results[key] = [MatchedIngredient(id, data)];
      _serverFresh.add(key);
    } catch (_) {
      // offline or failed — next lookup just retries via the cloud function
    }
  }

  /// Fetches the stored category for [id], or '' when unavailable.
  Future<String> categoryById(String id, String lang) async {
    try {
      final doc = await _col.doc(id).get();
      final data = doc.data();
      if (data == null) return '';
      return MatchedIngredient(id, data).category(lang);
    } catch (_) {
      return '';
    }
  }

  /// Cloud-function resolution; throws on failure so callers can react.
  Future<List<Suggestion>> resolveViaFunction(String query, String lang) async {
    final res = await FirebaseFunctions.instanceFor(region: _kFunctionsRegion)
        .httpsCallable(_kResolveFn)
        .call(<String, dynamic>{'query': query.trim(), 'lang': lang});
    final items = (res.data['items'] as List?) ?? const [];
    final keepQty = parseInput(query).quantity != null;
    return [
      for (final e in items)
        Suggestion.fromMap(Map<String, dynamic>.from(e as Map),
            keepQuantity: keepQty),
    ];
  }

  void invalidate() {
    _results.clear();
    _serverFresh.clear();
  }

  // ── internals ──────────────────────────────────────────────────────────────

  void _scheduleServerRefresh(String key, String text, String lang) {
    if (_serverFresh.contains(key)) return;
    _refreshNext = (key, text, lang);
    _refreshTimer?.cancel();
    // Debounced: while typing, only the prefix the user settles on is
    // verified against the server. Everything shown meanwhile came from cache.
    _refreshTimer = Timer(const Duration(milliseconds: 400), () async {
      final next = _refreshNext;
      if (next == null || _serverFresh.contains(next.$1)) return;
      try {
        final fresh = await _query(next.$2, next.$3); // server (default source)
        _serverFresh.add(next.$1);
        final old = _results[next.$1];
        _results[next.$1] = fresh;
        if (!_sameIds(old, fresh)) notifyListeners();
      } catch (_) {
        // offline — cached results stand, retried on the next keystroke
      }
    });
  }

  bool _sameIds(List<MatchedIngredient>? a, List<MatchedIngredient> b) {
    if (a == null || a.length != b.length) return false;
    final ids = a.map((m) => m.id).toSet();
    return b.every((m) => ids.contains(m.id));
  }

  // Note: Firestore may require a composite index for name.<lang> range
  // queries — check the Firebase console on first run.
  Future<List<MatchedIngredient>> _query(
      String trimmed, String lang, [Source? source]) async {
    final opts = source == null ? null : GetOptions(source: source);
    final langs = lang == 'en' ? const ['en'] : [lang, 'en'];
    final cap = capitalize(trimmed);

    final snaps = await Future.wait([
      for (final l in langs) ...[
        _col
            .where('name.$l', isGreaterThanOrEqualTo: cap)
            .where('name.$l', isLessThan: _prefixEnd(cap))
            .limit(20)
            .get(opts),
        _col
            .where('synonyms.$l', arrayContains: trimmed.toLowerCase())
            .limit(20)
            .get(opts),
      ],
    ]);

    final map = <String, MatchedIngredient>{};
    for (final s in snaps) {
      for (final d in s.docs) {
        map.putIfAbsent(d.id, () => MatchedIngredient(d.id, d.data()));
      }
    }
    return map.values.toList();
  }
}

// =============================================================================
// Pending resolution (shared by all hosts of the sheet)
// =============================================================================

final Set<String> _resolvingPending = {};

/// Resolves a `kPendingIngredient` item in place: local match first, then the
/// cloud function, then `kUnknownIngredient`. Host pages call this from their
/// list snapshot listener so items pending from a previous session (or added
/// by the other user) get resolved too. Safe to call repeatedly.
///
/// With [useFunction] false only the local match is tried and an unmatched
/// item is left pending. Shopping-list items use that while they are new: the
/// `resolvePendingShoppingItem` trigger resolves them on the server, even when
/// the app is closed, so asking the function as well would do the work twice.
///
/// ⚠ Requires "ingredientId" in the update rule's changedKeys().hasOnly([...]).
Future<void> resolvePendingItem(
    DocumentReference<Map<String, dynamic>> ref,
    String displayName,
    String lang,
    {bool useFunction = true}) async {
  if (!_resolvingPending.add(ref.id)) return;
  try {
    // The item's stored displayName and quantity are authoritative — a name may
    // legitimately contain a number that is part of the ingredient ("Dinkelmehl
    // 630"), not an amount — so resolution only fills in the ingredientId (and
    // category), leaving name and quantity untouched. resolveByName already
    // tries progressively shorter substrings, so the full name still matches.
    final id = await IngredientIndex.instance.resolveByName(displayName, lang, useFunction: useFunction);
    if (id == kPendingIngredient) return;
    final updates = <String, dynamic>{
      'ingredientId': id,
    };
    // Populate category from the resolved ingredient. The match results are
    // already cached from resolveByName so this is effectively free.
    if (id != kPendingIngredient && id != kUnknownIngredient) {
      final cat = await IngredientIndex.instance.categoryById(id, lang);
      if (cat.isNotEmpty) updates['category'] = cat;
    }
    await ref.update(updates);
  } catch (_) {
    // left pending; retried on next snapshot / startup
  } finally {
    _resolvingPending.remove(ref.id);
  }
}
