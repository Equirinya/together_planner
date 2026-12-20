import 'dart:math' as math;

import 'dart:async';

import 'package:couple_planner/features/recipes/services/meal_plan_service.dart' show removeCookingPlan;
import 'package:couple_planner/core/date_utils.dart';
import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';

import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:flutter_keyboard_visibility/flutter_keyboard_visibility.dart';

import 'package:shared_preferences/shared_preferences.dart';

import 'package:couple_planner/features/recipes/widgets/recipe_suggestion.dart';
import 'package:couple_planner/features/recipes/servings.dart';
import 'package:couple_planner/features/recipes/widgets/recipe_card.dart';
import 'package:couple_planner/features/recipes/widgets/suggested_row.dart';
import 'package:couple_planner/features/recipes/widgets/add_to_shopping_list_dialog.dart';
import 'package:couple_planner/features/recipes/widgets/empty_recipes_state.dart';
import 'package:couple_planner/features/recipes/widgets/planner_tiles.dart';
import 'package:couple_planner/features/recipes/services/adopt_public_recipe.dart';
import 'package:couple_planner/features/recipes/services/swipe_session_service.dart';
import 'package:couple_planner/features/recipes/services/recipe_actions.dart';
import 'package:couple_planner/features/recipes/services/recipe_suggestions.dart';
import 'package:couple_planner/features/recipes/pages/meal_plan_flow.dart';
import 'package:couple_planner/features/recipes/pages/swipe_to_plan_flow.dart';
import 'package:couple_planner/features/settings/recipe_suggestion_notifier.dart';
import 'package:couple_planner/features/settings/ai_feature_settings.dart';
import 'package:couple_planner/features/settings/recipe_feature_settings.dart';
import 'package:couple_planner/features/ai/ai_access.dart';
import 'package:couple_planner/core/firebase.dart';
import 'package:couple_planner/core/language.dart';

/// Lets a parent widget (the bottom-nav host) query whether the recipe page's
/// search is currently active and clear it, so a system back press can close
/// the search before falling through to the app's normal back behaviour.
class RecipePageController {
  VoidCallback? _clearSearch;
  final ValueNotifier<bool> hasSearch = ValueNotifier(false);
  final ValueNotifier<bool> keyboardVisible = ValueNotifier(false);

  /// Clears the search if one is active. Returns whether it did so.
  bool clearSearchIfActive() {
    if (!hasSearch.value) return false;
    _clearSearch?.call();
    return true;
  }
}

class RecipePage extends StatefulWidget {
  final String groupId;
  final bool shoppingListEnabled;
  final AiAccess access;
  final bool canEditPublicRecipes;
  final RecipePageController? controller;

  const RecipePage({
    super.key,
    required this.groupId,
    required this.shoppingListEnabled,
    required this.access,
    this.canEditPublicRecipes = false,
    this.controller,
  });

  @override
  State<RecipePage> createState() => _RecipePageState();
}

class _RecipePageState extends State<RecipePage>
    with RecipeSuggestionsMixin, SuggestedRowMixin, RecipeActionsMixin, WidgetsBindingObserver {
  @override
  late DocumentReference<Map<String, dynamic>> groupDoc;
  final int daysToShowPrior = 15;
  final int daysToShowFuture = 30;

  late StreamSubscription<bool> keyboardSubscription;
  bool keyboardVisible = false;
  final SearchController _searchController = SearchController();
  @override
  String searchQuery = '';

  final ScrollController _scrollController = ScrollController();

  bool _isDraggingSuggestion = false;
  bool _isDraggingPlan = false;

  bool _suggestionsEnabled = true;

  /// Where the "suggested for you" tiles go. Below the recipes by default,
  /// where there is room for more of them.
  bool _suggestionsOnTop = false;

  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? planListener;
  @override
  List<QueryDocumentSnapshot<Map<String, dynamic>>> cookingPlans = [];
  // Whether the cooking-plan stream has delivered its first snapshot yet.
  // The "Plan next days" trigger day depends on the latest planned day, so it
  // stays hidden until this is true — otherwise it would flash onto today's
  // tile (computed from the still-empty `cookingPlans`) and then jump once
  // the real data arrives.
  bool _plansLoaded = false;
  @override
  bool get plansLoaded => _plansLoaded;
  // Tracks the auto meal-plan trigger day across cooking-plan updates so a
  // move to a new day can fade out on the old one instead of just vanishing;
  // see the cooking-plan listener in initState and PlannerTiles.
  String? _lastTriggerDayKey;
  String? _fadingTriggerDayKey;
  Timer? _fadingTriggerTimer;
  // The group's one open Swipe to Plan session, if any. Drives the swipe half
  // of PlannerTiles: its label, its unread dot, and whether tapping it opens
  // the setup page or drops straight into the running session.
  SwipeSession? _swipeSession;
  StreamSubscription<SwipeSession?>? _swipeSessionListener;
  Timer? _swipeResubscribeTimer;

  /// The Smart Meal Planner half is AI, so it follows both the server-side
  /// entitlement and the local switch.
  bool get _showMealPlannerTile =>
      widget.access.canUseMealPlanner && AiFeatureSettings.mealPlannerEnabled.value;

  /// The swipe half is not: its deck is drawn from recipes that already exist,
  /// so it costs nothing and stays available to groups without AI access.
  ///
  /// Three things decide whether it shows, in this order:
  ///
  /// 1. **A running vote wins over everything.** If this user is one of its
  ///    participants, the tile appears even with the feature switched off —
  ///    the switch is a preference about clutter, not a way to silently drop
  ///    out of a decision other people are waiting on.
  /// 2. **Non-participants see nothing.** Someone left out of a running vote
  ///    can't join it and can't start a second one (there's only ever one open
  ///    session per group), so offering them a button that could only fail
  ///    would be worse than offering nothing.
  /// 3. Otherwise it's the plain start case: needs the switch on, and at least
  ///    one recipe to build a deck from.
  bool get _showSwipeTile {
    final session = _swipeSession;
    if (session != null) {
      return session.isParticipant(auth.currentUser?.uid ?? '');
    }
    return RecipeFeatureSettings.swipeToPlanEnabled.value && recipes.isNotEmpty;
  }
  final Set<String> _deletingPlanIds = {};
  // Two listeners feed the merged [recipes] window: one ordered by
  // `createdAt` so freshly added recipes are always loaded, one ordered by
  // `lastUsedAt` so recently-cooked recipes are always loaded. A single
  // `orderBy` would silently drop every doc missing that field from the
  // query entirely (Firestore excludes docs without the ordered field), so
  // one query alone can't guarantee both "new" and "recently used" recipes
  // are in the loaded window — see [_subscribeRecipes].
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? recipesByCreatedListener;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? recipesByUsedListener;
  List<QueryDocumentSnapshot<Map<String, dynamic>>> _recipesByCreated = [];
  List<QueryDocumentSnapshot<Map<String, dynamic>>> _recipesByUsed = [];
  @override
  List<QueryDocumentSnapshot<Map<String, dynamic>>> recipes = [];
  @override
  List<QueryDocumentSnapshot<Map<String, dynamic>>> searchedRecipes = [];

  // Growable window over the group's recipes: the listener starts at [_recipeLimit]
  // and grows by [_recipePageSize] whenever the grid is scrolled near its end and
  // the previous page came back full (so more recipes likely exist).
  static const int _recipePageSize = 50;
  int _recipeLimit = _recipePageSize;
  bool _recipesMaybeMore = true;
  // While searching, the window is widened to cover the whole group so search
  // isn't limited to whatever page happened to be loaded already.
  static const int _allRecipesLimit = 1000;
  bool _searchActive = false;
  // True once the recipes stream has delivered its first snapshot, so the
  // "no recipes yet" empty state doesn't flash on briefly before real data
  // arrives.
  bool _recipesLoaded = false;
  @override
  bool get recipesLoaded => _recipesLoaded;

  // GlobalKey on the + button, handed to [EmptyRecipesState] so its guidance
  // arrow can point at the button's real measured position.
  final GlobalKey _plusButtonKey = GlobalKey();

  // How often each recipe has been cooked (past cooking-plan entries within
  // [_usageWindowDays]) and which recipes are already planned in the future.
  // Drives the "cook again" ordering of the recipe grid; usage is read from the
  // cooking plans rather than stored on the recipe.
  static const int _usageWindowDays = 180;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? usageListener;
  @override
  Map<String, int> usageCounts = {};
  @override
  Set<String> futurePlanned = {};
  @override
  Map<String, DateTime> lastUsedDates = {};

  // Freezes each recipe's "cook again" score the first time it's computed, so
  // adding it to the plan (or otherwise changing its usage data) doesn't
  // instantly reshuffle the grid mid-session — e.g. while adding the same
  // recipe to several days in a row. The grid re-settles into a fresh order
  // on the next app start.
  @override
  final Map<String, double> scoreCache = {};
  // Guards scoreCache against caching scores computed before the usage
  // stream's first snapshot arrives (which would otherwise freeze every
  // recipe at a wrong, history-less score for the rest of the session).
  @override
  bool usageLoaded = false;

  // Optimistic override for a plan's day while a move is in flight: set
  // synchronously the moment a drop is accepted, so the card jumps to its new
  // day immediately instead of briefly reappearing on the old one while the
  // Firestore write round-trips back through the cooking-plan listener.
  // Cleared once that listener's snapshot confirms the new value.
  final Map<String, Timestamp> _pendingPlannedFor = {};

  // One stable GlobalKey per cooking-plan id, used to compute drop position.
  final Map<String, GlobalKey> _planCardKeys = {};
  GlobalKey _planKey(String planId) =>
      _planCardKeys.putIfAbsent(planId, () => GlobalKey());

  // Shopping-list rows preloaded when a recipe drag starts, keyed by recipe id,
  // so the add-to-shopping-list dialog can open instantly.
  final Map<String, Future<List<IngPreload>>> _ingredientPreload = {};

  Future<List<IngPreload>> _preloadIngredients(String recipeId) =>
      _ingredientPreload.putIfAbsent(
        recipeId,
            () => AddToShoppingListDialogState.loadRows(groupDoc, recipeId),
      );

  // Live drop preview: the day (by date key) currently hovered and the index at
  // which a dropped card would be inserted, used to open a gap in that day.
  String? _hoverDayKey;
  int _hoverIndex = -1;

  // Days whose hover gap just closed because of a drop (rather than the
  // pointer simply leaving), so the closing padding snaps to 0 instead of
  // animating there. Without this, a card mid-way through opening its gap
  // would visibly shrink back to 0 underneath the just-dropped card instead
  // of the gap simply being gone. Cleared after the next frame so later
  // hovers still animate normally.
  final Set<String> _justDroppedDayKeys = {};

  int _computeInsertIndex(
      List<QueryDocumentSnapshot<Map<String, dynamic>>> dayPlans,
      double pointerDy,
      ) {
    int insertIdx = dayPlans.length;
    for (int i = 0; i < dayPlans.length; i++) {
      final box = _planKey(dayPlans[i].id).currentContext?.findRenderObject()
      as RenderBox?;
      if (box == null) continue;
      final midY = box.localToGlobal(Offset(0, box.size.height / 2)).dy;
      if (pointerDy < midY) {
        insertIdx = i;
        break;
      }
    }
    return insertIdx;
  }

  /// The day the "Plan the next days" button sits on: the day right after the
  /// group's last currently-planned day, or today if nothing is planned
  /// ahead. By construction this guarantees the auto-planner's window can
  /// never contain an already-planned day.
  DateTime get _triggerDate {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    DateTime? latestPlanned;
    for (final plan in cookingPlans) {
      final ts = plan['plannedFor'];
      if (ts is! Timestamp) continue;
      final d = ts.toDate();
      final day = DateTime(d.year, d.month, d.day);
      if (day.isBefore(today)) continue;
      if (latestPlanned == null || day.isAfter(latestPlanned)) latestPlanned = day;
    }
    return latestPlanned == null ? today : latestPlanned.add(const Duration(days: 1));
  }

  /// Opens the auto meal-plan flow starting on [day], with the days stepper
  /// clamped to how much of the rendered carousel window remains ahead.
  void _openMealPlanFlow(DateTime day) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => MealPlanSettingsPage(
          groupId: widget.groupId,
          groupDoc: groupDoc,
          startDate: day,
          maxDays: _maxPlanDaysFrom(day),
          access: widget.access,
        ),
      ),
    );
  }

  /// Opens Swipe to Plan. With no session running that means the setup page;
  /// with one already open it jumps straight into whichever step the user
  /// belongs on, since re-configuring a vote other people are already swiping
  /// isn't a thing they can do.
  void _openSwipeFlow(DateTime day) {
    final session = _swipeSession;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => session == null
            ? MealPlanSettingsPage(
                groupId: widget.groupId,
                groupDoc: groupDoc,
                startDate: day,
                maxDays: _maxPlanDaysFrom(day),
                access: widget.access,
                mode: MealPlanMode.swipe,
              )
            : SwipeToPlanFlow(groupDoc: groupDoc, sessionId: session.id),
      ),
      // Don't rely on the stream alone to have caught up by the time the user
      // is looking at the tile again: popping back must never show "Swipe to
      // Plan" for a session that is actually running.
    ).then((_) => _refreshSwipeSession());
  }

  int _maxPlanDaysFrom(DateTime day) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final lastRendered = today.add(Duration(days: daysToShowFuture - 1));
    return (lastRendered.difference(day).inDays + 1).clamp(1, 14);
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.controller?._clearSearch = _clearSearch;
    groupDoc = firestore.collection('groups').doc(widget.groupId);

    final cookingPlanStream = groupDoc
        .collection('cooking_plan')
        .where(
      'plannedFor',
      isGreaterThan: Timestamp.fromDate(
        DateTime.now().subtract(Duration(days: daysToShowPrior)),
      ),
    )
        .orderBy('plannedFor')
        .snapshots();
    planListener = cookingPlanStream.listen((snapshot) {
      setState(() {
        cookingPlans = snapshot.docs;
        _plansLoaded = true;
        // Drop any optimistic override once the real snapshot confirms the
        // same value (or the plan is simply gone, e.g. deleted mid-move).
        _pendingPlannedFor.removeWhere((id, ts) {
          final match = cookingPlans.where((p) => p.id == id);
          if (match.isEmpty) return true;
          return match.first['plannedFor'] == ts;
        });
        final newTriggerDate = _triggerDate;
        final newTriggerDayKey =
            '${newTriggerDate.year}-${newTriggerDate.month}-${newTriggerDate.day}';
        if (_lastTriggerDayKey != null && _lastTriggerDayKey != newTriggerDayKey) {
          _fadingTriggerDayKey = _lastTriggerDayKey;
          _fadingTriggerTimer?.cancel();
          _fadingTriggerTimer = Timer(const Duration(milliseconds: 300), () {
            if (mounted) setState(() => _fadingTriggerDayKey = null);
          });
        }
        _lastTriggerDayKey = newTriggerDayKey;
      });
      _maybeRefreshEmptyGroupSuggestedRow();
    }, onError: (Object e) => debugPrint('Cooking plan listener error: $e'));

    _subscribeSwipeSession();
    // Read as a plain `.value` in [_showSwipeTile], so the tile needs a nudge
    // to reflect the switch being flipped in Settings and back.
    RecipeFeatureSettings.swipeToPlanEnabled.addListener(_onSwipeSettingChanged);

    _subscribeRecipes();
    _scrollController.addListener(_maybeLoadMoreRecipes);

    // A longer window over the cooking plans, used only to derive how often each
    // recipe is cooked (and whether it is already planned ahead) for ordering.
    final usageStream = groupDoc
        .collection('cooking_plan')
        .where(
          'plannedFor',
          isGreaterThan: Timestamp.fromDate(
            DateTime.now().subtract(Duration(days: _usageWindowDays)),
          ),
        )
        .snapshots();
    usageListener = usageStream.listen((snapshot) {
      final counts = <String, int>{};
      final future = <String>{};
      final lastUsed = <String, DateTime>{};
      final now = DateTime.now();
      for (final d in snapshot.docs) {
        final rid = d.data()['recipe'];
        final when = (d.data()['plannedFor'] as Timestamp?)?.toDate();
        if (rid is! String || when == null) continue;
        if (when.isAfter(now)) {
          future.add(rid);
        } else {
          counts[rid] = (counts[rid] ?? 0) + 1;
          final prev = lastUsed[rid];
          if (prev == null || when.isAfter(prev)) lastUsed[rid] = when;
        }
      }
      setState(() {
        usageCounts = counts;
        futurePlanned = future;
        lastUsedDates = lastUsed;
        usageLoaded = true;
        generateSearchedRecipes();
      });
    }, onError: (Object e) => debugPrint('Cooking plan usage listener error: $e'));

    final keyboardVisibilityController = KeyboardVisibilityController();
    keyboardSubscription = keyboardVisibilityController.onChange.listen((visible) {
      if (!visible) FocusManager.instance.primaryFocus?.unfocus();
      setState(() => keyboardVisible = visible);
      widget.controller?.keyboardVisible.value = visible;
    });

    // Dietary preferences drive the AI name suggestions, which public recipes
    // match, and the "suggested for you" row.
    _initSuggestions();
    RecipeSuggestionNotifier.instance.addListener(_initSuggestions);
  }

  Future<void> _initSuggestions() async {
    await loadDismissed();
    final prefs = await SharedPreferences.getInstance();
    _suggestionsEnabled = prefs.getBool('recipe_suggestions_enabled') ?? true;
    _suggestionsOnTop = prefs.getBool('recipe_suggestions_on_top') ?? false;
    final uid = auth.currentUser?.uid;
    // Fetch dietary prefs and the suggested row concurrently rather than
    // sequentially, so the row's own network round trips overlap the
    // preference read. `dietaryReady` hands the row that read, which it awaits
    // before ranking — the two requests race, and whichever order they land in
    // the row is still ordered against the real preferences.
    final dietaryFuture = uid == null ? null : _loadDietaryPreferences(uid);
    dietaryReady = dietaryFuture;
    final rowFuture = _suggestionsEnabled ? loadSuggestedRow() : null;
    if (dietaryFuture != null) await dietaryFuture;
    if (mounted) setState(() {});
    if (rowFuture != null) await rowFuture;
  }

  // The initial loadSuggestedRow() call (in _initSuggestions) races the
  // recipes/cooking-plan listeners above, so it can't reliably tell a
  // genuinely empty group apart from one whose data just hasn't arrived yet.
  // Once both streams have delivered their first snapshot, reload the row
  // once so a truly empty group picks up loadSuggestedRow's empty-group
  // sorting (see suggested_row.dart).
  bool _emptyGroupRowChecked = false;
  void _maybeRefreshEmptyGroupSuggestedRow() {
    if (_emptyGroupRowChecked || !_recipesLoaded || !_plansLoaded) return;
    _emptyGroupRowChecked = true;
    if (_suggestionsEnabled && recipes.isEmpty && cookingPlans.isEmpty) {
      loadSuggestedRow();
    }
  }

  Future<void> _loadDietaryPreferences(String uid) async {
    try {
      final d =
          await firestore.collection('users').doc(uid).get();
      dietary = List<String>.from(d.data()?['dietaryPreferences'] ?? []);
    } catch (_) {}
  }

  @override
  void didUpdateWidget(covariant RecipePage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.controller != oldWidget.controller) {
      oldWidget.controller?._clearSearch = null;
      widget.controller?._clearSearch = _clearSearch;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    // On a group switch the next group's page registers itself before this
    // one is disposed, so only clear the hook while it is still ours.
    if (widget.controller?._clearSearch == _clearSearch) widget.controller?._clearSearch = null;
    RecipeSuggestionNotifier.instance.removeListener(_initSuggestions);
    planListener?.cancel();
    _swipeSessionListener?.cancel();
    _swipeResubscribeTimer?.cancel();
    RecipeFeatureSettings.swipeToPlanEnabled.removeListener(_onSwipeSettingChanged);
    _fadingTriggerTimer?.cancel();
    recipesByCreatedListener?.cancel();
    recipesByUsedListener?.cancel();
    usageListener?.cancel();
    keyboardSubscription.cancel();
    for (final sub in imageTrackSubs) {
      sub.cancel();
    }
    disposeSuggestions();
    _scrollController.removeListener(_maybeLoadMoreRecipes);
    _scrollController.dispose();
    super.dispose();
  }

  // The suggested row is seeded by calendar day (see loadSuggestedRow), so a
  // session left open across midnight would otherwise keep showing
  // yesterday's picks until the app is restarted. Re-check on resume.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      if (_suggestionsEnabled) refreshSuggestedRowIfStale();
      _refreshSwipeSession();
    }
  }

  void _onSwipeSettingChanged() {
    if (mounted) setState(() {});
  }

  /// (Re)subscribes to the group's open swipe session.
  ///
  /// A Firestore listener that errors is dead permanently — it does not retry —
  /// so a single transient failure (say, the query running a beat before auth
  /// settles on a cold start) would otherwise leave the planner tile stuck on
  /// "Swipe to Plan" for the rest of the app's life, and tapping it would try
  /// to start a second session. Hence the re-subscribe on error.
  void _subscribeSwipeSession() {
    _swipeSessionListener?.cancel();
    _swipeSessionListener = watchOpenSwipeSession(groupDoc).listen(
      (session) {
        if (mounted) setState(() => _swipeSession = session);
      },
      onError: (Object e) {
        debugPrint('Swipe session listener error: $e');
        _swipeSessionListener?.cancel();
        _swipeSessionListener = null;
        _swipeResubscribeTimer?.cancel();
        _swipeResubscribeTimer = Timer(const Duration(seconds: 3), () {
          if (mounted) _subscribeSwipeSession();
        });
      },
    );
  }

  /// One-shot re-read, used where waiting on the stream isn't good enough:
  /// coming back from the swipe flow, and resuming the app. Also revives a
  /// listener that died, so the tile can't stay stale.
  Future<void> _refreshSwipeSession() async {
    if (_swipeSessionListener == null) _subscribeSwipeSession();
    try {
      final session = await fetchOpenSwipeSession(groupDoc);
      if (mounted) setState(() => _swipeSession = session);
    } catch (e) {
      debugPrint('Swipe session refresh error: $e');
    }
  }

  /// (Re)subscribes to the group's recipes.
  ///
  /// A good "cook again" ranking (see [_rankOwnRecipes]) needs both freshly
  /// *added* recipes (`createdAt`) and recently *cooked* ones (`lastUsedAt`)
  /// to actually be present in the loaded window — but a single `orderBy`
  /// can't deliver both: Firestore excludes any doc missing the ordered
  /// field from the query entirely, so ordering by `lastUsedAt` alone drops
  /// every never-cooked recipe (no `lastUsedAt` yet), and ordering by
  /// `createdAt` alone can miss an old recipe that was just cooked again. So
  /// this runs two queries — one per field — and merges their docs
  /// (de-duplicated by id) into [recipes]; the grid itself is then re-ranked
  /// client-side by [_rankOwnRecipes] when not searching.
  ///
  /// The `createdAt` query stays fixed at [_recipePageSize]: any freshly
  /// added recipe is guaranteed to be among the newest [_recipePageSize] by
  /// creation time, so it never needs to grow. Only the `lastUsedAt` query
  /// grows with [_recipeLimit] as the grid is scrolled (see
  /// [_maybeLoadMoreRecipes]), since older recipes further down the "cook
  /// again" ranking are what scrolling is meant to surface.
  ///
  /// While searching, both queries widen to [_allRecipesLimit] so search
  /// isn't limited to whatever page happened to be loaded already; search
  /// re-sorts by match score anyway, so which query surfaced a doc doesn't
  /// matter there.
  void _subscribeRecipes() {
    recipesByCreatedListener?.cancel();
    recipesByUsedListener?.cancel();
    final createdLimit = _searchActive ? _allRecipesLimit : _recipePageSize;
    final usedLimit = _searchActive ? _allRecipesLimit : _recipeLimit;
    final collection = groupDoc.collection('recipes');

    void mergeAndPublish() {
      final byId = <String, QueryDocumentSnapshot<Map<String, dynamic>>>{};
      for (final d in _recipesByCreated) {
        byId[d.id] = d;
      }
      for (final d in _recipesByUsed) {
        byId[d.id] = d;
      }
      setState(() {
        recipes = byId.values.toList();
        _recipesLoaded = true;
        // A full page on the (growable) lastUsedAt query means there may be
        // more to load on scroll; the createdAt query never grows so it
        // doesn't factor into "more available".
        _recipesMaybeMore = !_searchActive && _recipesByUsed.length >= usedLimit;
        generateSearchedRecipes();
      });
      _maybeRefreshEmptyGroupSuggestedRow();
    }

    recipesByCreatedListener = collection
        .orderBy('createdAt', descending: true)
        .limit(createdLimit)
        .snapshots()
        .listen((snapshot) {
      _recipesByCreated = snapshot.docs;
      mergeAndPublish();
    }, onError: (Object e) => debugPrint('Recipes (createdAt) listener error: $e'));

    recipesByUsedListener = collection
        .orderBy('lastUsedAt', descending: true)
        .limit(usedLimit)
        .snapshots()
        .listen((snapshot) {
      _recipesByUsed = snapshot.docs;
      mergeAndPublish();
    }, onError: (Object e) => debugPrint('Recipes (lastUsedAt) listener error: $e'));
  }

  /// Grows the recipe window when the grid is scrolled near its end, so groups
  /// with more than a page of recipes keep loading further ones on demand.
  void _maybeLoadMoreRecipes() {
    if (!_recipesMaybeMore) return;
    // Only the lastUsedAt query grows with _recipeLimit (see
    // _subscribeRecipes); the createdAt query stays fixed at _recipePageSize.
    if (_recipesByUsed.length < _recipeLimit) return; // current page not full yet
    final pos = _scrollController.position;
    if (pos.pixels < pos.maxScrollExtent - 600) return;
    _recipeLimit += _recipePageSize;
    _subscribeRecipes();
  }

  // Recipe ranking (usage-based "cook again" ordering) and search filtering
  // live in [RecipeSuggestionsMixin.generateSearchedRecipes].

  // The already-loaded recipe document data for [recipeId], if it's among the
  // streamed recipes, so the detail page can paint its image/title immediately
  // during the open transition instead of flashing a loading state.
  Map<String, dynamic>? _recipeDataFor(String recipeId) {
    for (final r in recipes) {
      if (r.id == recipeId) return r.data();
    }
    return null;
  }

  /// Tapping a tag chip in the recipe detail page: close it and run a tag
  /// search for that tag in the grid below.
  @override
  void onDetailTagTap(String tag) {
    Navigator.of(context).pop();
    final value = '#$tag ';
    _searchController.text = value;
    searchQuery = value;
    widget.controller?.hasSearch.value = true;
    generateSearchedRecipes();
    onSearchChangedAi(value);
    if (_scrollController.hasClients) _scrollController.jumpTo(0);
  }

  /// Clears the search field, reverting the recipe grid to its unsearched
  /// state. Shared by the search bar's clear button and the back-button
  /// handling in the app's bottom-nav host (which clears search on the first
  /// back press before falling through to the normal back behaviour).
  void _clearSearch() {
    _searchController.clear();
    searchQuery = '';
    adoptingSuggestions.clear();
    widget.controller?.hasSearch.value = false;
    if (_searchActive) {
      _searchActive = false;
      _subscribeRecipes();
    }
    generateSearchedRecipes();
    onSearchChangedAi('');
  }

  /// Computes a [Timestamp] at the midpoint of the gap between the plan at
  /// [index − 1] and [index] within [plans] for [day], then creates or moves
  /// the dragged [data] to that position.
  ///
  /// The outer [DragTarget] per day deliberately has no [onAcceptWithDetails]
  /// and only provides the colour highlight. All actual drops are routed here
  /// through the inner per-plan targets and the append-zone target, which
  /// avoids double-firing from nested DragTargets.
  @override
  Future<void> handleDrop(
      DateTime day,
      List<QueryDocumentSnapshot<Map<String, dynamic>>> plans,
      int index,
      DocumentSnapshot<Map<String, dynamic>> data,
      ) async {
    final start = DateTime(day.year, day.month, day.day);
    final end = start.add(const Duration(days: 1));

    // Exclude the dragged plan from neighbour computation (no-op for recipes).
    final others = plans.where((p) => p.id != data.id).toList();

    // When the dragged item sat before the drop position in the original list,
    // its removal shifts every subsequent index down by one in `others`.
    int insertIdx = index;
    final selfOrigIdx = plans.indexWhere((p) => p.id == data.id);
    if (selfOrigIdx >= 0 && selfOrigIdx < index) {
      insertIdx = (index - 1).clamp(0, others.length);
    }

    final beforeDt = insertIdx <= 0
        ? start
        : (others[insertIdx - 1]['plannedFor'] as Timestamp).toDate();
    final afterDt = insertIdx >= others.length
        ? end
        : (others[insertIdx]['plannedFor'] as Timestamp).toDate();
    final ts = Timestamp.fromDate(
      beforeDt.add(
        Duration(milliseconds: afterDt.difference(beforeDt).inMilliseconds ~/ 2),
      ),
    );

    if (data.reference.parent.id == 'recipes') {
      // A recipe without a count is planned for the default (see servings.dart).
      final servings = amountsServingsOf(data.data());
      // Create the document reference synchronously and write without awaiting,
      // so the dialog can open immediately instead of waiting for the write.
      final planRef = groupDoc.collection('cooking_plan').doc();
      planRef.set({
        'recipe': data.id,
        'plannedFor': ts,
        'servings': servingsForStore(servings),
      });
      // Note: we deliberately don't touch the recipe's `lastUsedAt` field
      // here. Ranking derives "last used" live from the cooking_plan
      // collection (see usageListener/_lastUsedDates below), so it stays in
      // sync automatically when a plan is moved or removed instead of
      // getting stuck at whatever this write set it to.
      if (widget.shoppingListEnabled && mounted) {
        // Resolve the rows first (preloaded when dragging started, or a fresh
        // load) so the dialog only opens when the recipe actually has
        // ingredients to add — no loading dialog flashes for empty recipes.
        final rowsFuture = _ingredientPreload[data.id] ?? _preloadIngredients(data.id);
        _ingredientPreload.remove(data.id); // avoid serving stale preference data
        final rows = await rowsFuture;
        if (rows.isNotEmpty && mounted) {
          showDialog(
            context: context,
            builder: (_) => AddToShoppingListDialog(
              group: groupDoc,
              recipeId: data.id,
              planRef: planRef,
              baseServings: servings,
              preloadedRows: rows,
            ),
          );
        }
      }
    } else if (data.reference.parent.id == 'cooking_plan') {
      setState(() => _pendingPlannedFor[data.id] = ts);
      data.reference.update({'plannedFor': ts});
    }
  }

  /// Removes a cooking-plan document and subtracts its contributed ingredient
  /// quantities from the shopping list (deletes shopping-list entries that
  /// reach zero).
  Future<void> _removePlan(DocumentReference<Map<String, dynamic>> planRef) async {
    setState(() => _deletingPlanIds.add(planRef.id));
    await removeCookingPlan(groupDoc, planRef);
    if (mounted) setState(() => _deletingPlanIds.remove(planRef.id));
  }

  /// A group recipe as a draggable grid tile (open on tap, drag onto a day).
  /// Shared by the searched-recipes grid and by a suggestion tile that has
  /// just transformed into its adopted recipe.
  /// [streamCard] makes the resting card render from the live recipe document
  /// (see [RecipeCard], which streams when its `data` is null) instead of a
  /// fixed snapshot, so a just-adopted tile picks up its image once it lands.
  Widget _privateRecipeTile(
      DocumentSnapshot<Map<String, dynamic>> e, int crossAxisCount,
      {bool streamCard = false, VoidCallback? onMissing}) {
    final data = e.data() ?? const <String, dynamic>{};
    return LongPressDraggable<DocumentSnapshot<Map<String, dynamic>>>(
      key: ValueKey(e.id),
      data: e,
      onDragStarted: () => _preloadIngredients(e.id),
      feedback: RecipeCard(recipeId: e.id, groupCollection: groupDoc, data: data, crossAxisCount: crossAxisCount),
      childWhenDragging:
          RecipeCard(recipeId: e.id, groupCollection: groupDoc, data: data, crossAxisCount: crossAxisCount),
      child: RecipeOpenContainer(
        recipeId: e.id,
        groupId: widget.groupId,
        groupDoc: groupDoc,
        access: widget.access,
        initialData: data,
        onTagTap: onDetailTagTap,
        child: RecipeCard(recipeId: e.id, groupCollection: groupDoc, data: streamCard ? null : data, crossAxisCount: crossAxisCount, onMissing: streamCard ? onMissing : null),
      ),
    );
  }

  /// A search-grid suggestion tile. Normally a draggable idea; once it has been
  /// dragged onto the save zone or a day it shows in-place loading (not
  /// draggable), then transforms into its adopted recipe as soon as that
  /// recipe's doc has loaded — see [adoptingSuggestions].
  /// The search text as a tile that creates an empty recipe of that name and
  /// opens it. Drawn like the link tile, grey like it, since neither is a
  /// recipe yet.
  Widget _createEmptyRecipeTile(String name, int crossAxisCount) {
    return GestureDetector(
      onTap: () => addNewRecipe(name: name),
      child: RecipeSuggestionCard(
        suggestion: RecipeSuggestion(kind: SuggestionKind.name, title: name),
        crossAxisCount: crossAxisCount,
        icon: Icons.note_add_outlined,
      ),
    );
  }

  Widget _suggestionGridTile(RecipeSuggestion s, int crossAxisCount) {
    final key = suggestionKey(s);
    if (adoptingSuggestions.containsKey(key)) {
      final doc = adoptingSuggestions[key];
      if (doc != null) {
        return _privateRecipeTile(doc, crossAxisCount, streamCard: true,
            onMissing: () {
          if (mounted && adoptingSuggestions.containsKey(key)) {
            setState(() => adoptingSuggestions.remove(key));
          }
        });
      }
      // Loading: the drop was accepted but the recipe isn't ready to drag yet.
      // A dimmed card with a large centred spinner, matching the card's rounded
      // shape, so it reads clearly as "saving" in place.
      return AbsorbPointer(
        child: Stack(
          fit: StackFit.passthrough,
          children: [
            RecipeSuggestionCard(suggestion: s, crossAxisCount: crossAxisCount),
            Positioned.fill(
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: const ColoredBox(
                    color: Colors.black45,
                    child: Center(
                      child: CupertinoActivityIndicator(radius: 16, color: Colors.white),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }
    return LongPressDraggable<RecipeSuggestion>(
      data: s,
      onDragStarted: () {
        setState(() => _isDraggingSuggestion = true);
        if (s.kind == SuggestionKind.public && s.publicId != null) {
          publicPreload.putIfAbsent(s.publicId!, () => preloadPublicRecipe(s.publicId!));
        }
      },
      onDragEnd: (_) => setState(() => _isDraggingSuggestion = false),
      onDraggableCanceled: (_, __) => setState(() => _isDraggingSuggestion = false),
      feedback: RecipeSuggestionCard(suggestion: s, crossAxisCount: crossAxisCount),
      childWhenDragging: RecipeSuggestionCard(suggestion: s, crossAxisCount: crossAxisCount),
      child: GestureDetector(
        onTap: () => openSuggestion(s),
        child: RecipeSuggestionCard(suggestion: s, crossAxisCount: crossAxisCount),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final displaySize = MediaQuery.of(context).size;
    final colorScheme = Theme.of(context).colorScheme;
    final isTablet = displaySize.shortestSide >= 600;
    final crossAxisCount = isTablet
        ? (displaySize.width < displaySize.height
        ? 5
        : displaySize.width ~/ (displaySize.height / 5))
        : (displaySize.width < displaySize.height
        ? 3
        : displaySize.width ~/ (displaySize.height / 3));
    final carouselWeights =
    isTablet ? const <int>[1, 2, 2, 2, 2, 1] : const <int>[1, 3, 3, 1];
    final planCrossAxisCount =
    isTablet && displaySize.width < displaySize.height ? 5 : 3;
    final smallerdim = displaySize.width < displaySize.height
        ? displaySize.width
        : displaySize.height;
    // Actual rendered height of a plan's RecipeCard (see its own
    // smallerdim/crossAxisCount * 3/4 sizing), used so the drop-preview gap
    // matches the real card instead of a rough guess.
    final planCardHeight = smallerdim / planCrossAxisCount * 3 / 4;

    // Drop suggestions for public recipes already adopted into this group so
    // they are not offered again. Adopted recipes carry the source id.
    final adoptedPublicIds = {
      for (final r in recipes)
        if (r.data()['sourcePublicId'] != null)
          r.data()['sourcePublicId'] as String,
    };
    final suggestedPool = this.suggestedPool
        .where((s) => !adoptedPublicIds.contains(s.publicId))
        .toList();
    final bool showSuggestedRow = _suggestionsEnabled &&
        suggestedPool.isNotEmpty &&
        !keyboardVisible &&
        searchQuery.trim().isEmpty;
    // With no recipes yet there is no "below" to speak of, and the empty state
    // is laid out around suggestions at the top.
    final suggestionsOnTop = _suggestionsOnTop || recipes.isEmpty;
    final isPortrait = displaySize.width < displaySize.height;
    // Suggestion tiles shown while searching, de-duplicated so a public/AI idea
    // never repeats a recipe the group already has (matched by title, or an
    // already-adopted public recipe) nor another suggestion with the same title.
    final ownRecipeNames = {
      for (final r in searchedRecipes)
        (r.data()['name'] ?? '').toString().trim().toLowerCase(),
    };
    final seenSuggestionTitles = <String>{};
    final suggestionTiles = <RecipeSuggestion>[];
    for (final s in [...publicSuggestions, ...suggestions]) {
      // A suggestion mid-adoption keeps its slot (transforming in place), even
      // once the adopted recipe would otherwise dedupe it away by name/source.
      final adopting = adoptingSuggestions.containsKey(suggestionKey(s));
      if (!adopting && s.publicId != null && adoptedPublicIds.contains(s.publicId)) continue;
      final t = s.title.trim().toLowerCase();
      if (t.isNotEmpty) {
        if (!adopting && ownRecipeNames.contains(t)) continue;
        if (!seenSuggestionTitles.add(t)) continue;
      }
      suggestionTiles.add(s);
    }
    // The private recipe ids that a currently-shown suggestion tile has
    // transformed into, so they aren't also rendered in the searched-recipes
    // section above (which would double them up).
    final adoptingRecipeIds = <String>{
      for (final s in suggestionTiles)
        if (adoptingSuggestions[suggestionKey(s)] != null)
          adoptingSuggestions[suggestionKey(s)]!.id,
    };
    final suggestedTopOffset = showSuggestedRow && suggestionsOnTop
        ? smallerdim / crossAxisCount * 3 / 4 + 1 + SuggestedRowWidget.labelHeight
        : (widget.access.canUseSearchIdeas && suggestionTiles.isNotEmpty)
            ? smallerdim / crossAxisCount * 3 / 4 + 1
            : 0.0;

    final triggerDate = _triggerDate;
    final triggerDayKey = '${triggerDate.year}-${triggerDate.month}-${triggerDate.day}';

    // The search as the name of a new recipe. Not for a link (the + button
    // makes those from the page), a tag search, or a name the group has.
    final typed = searchQuery.trim();
    final String? newRecipeName = typed.isEmpty ||
            typed.startsWith('#') ||
            extractUrl(typed) != null ||
            recipes.any((r) => (r.data()['name'] ?? '').toString().trim().toLowerCase() == typed.toLowerCase())
        ? null
        : '${typed[0].toUpperCase()}${typed.substring(1)}';

    // A link in the search: the add button makes the recipe from the page in
    // one tap (see openCreateMenu), and shows it.
    final linkReady = extractUrl(typed) != null &&
        widget.access.canGenerateRecipes &&
        AiFeatureSettings.generationEnabled.value;

    final showEmptyRecipesState =
        recipes.isEmpty && searchQuery.trim().isEmpty && _recipesLoaded;
    final showShareTip = recipes.isNotEmpty &&
        searchQuery.trim().isEmpty &&
        widget.access.canGenerateRecipes;
    // Space reserved at the end of the scrollable content so the last row
    // (grid row, or the share tip when it's showing) clears the floating
    // search bar/+ button instead of sitting underneath it.
    final bottomBarClearance = MediaQuery.of(context).viewInsets.bottom + 72 + 32;

    final suggestedRow = SuggestedRowWidget(
      key: ValueKey(Object.hashAll(suggestedPool.map((s) => s.publicId))),
      pool: suggestedPool,
      onDismiss: dismissSuggested,
      groupId: widget.groupId,
      access: widget.access,
      canEditPublicRecipes: widget.canEditPublicRecipes,
      crossAxisCount: crossAxisCount,
      // At the bottom: two rows in portrait, one (already wider) in landscape.
      rows: !suggestionsOnTop && isPortrait ? 2 : 1,
      atBottom: !suggestionsOnTop,
      onTagTap: onDetailTagTap,
      onDragStarted: () => setState(() => _isDraggingSuggestion = true),
      onDragEnd: () => setState(() => _isDraggingSuggestion = false),
      onDragStartedWithSuggestion: (s) {
        if (s.publicId != null) {
          publicPreload.putIfAbsent(s.publicId!, () => preloadPublicRecipe(s.publicId!));
        }
      },
    );

    return Column(
      mainAxisSize: MainAxisSize.max,
      children: [
        // ── Day carousel ──────────────────────────────────────────────
        AnimatedSize(
          alignment: Alignment.topCenter,
          duration: const Duration(milliseconds: 300),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: displaySize.height / (keyboardVisible ? 4 : 3),
              minHeight: displaySize.height / 4,
            ),
            // The width a day's content has at rest (the widest weight). Plan
            // cards lay out once at this width and are only cropped while a
            // day narrows during scrolling, so nothing in them moves or rewraps.
            child: LayoutBuilder(builder: (context, carouselConstraints) {
            final restDayWidth = carouselConstraints.maxWidth *
                    carouselWeights.reduce(math.max) /
                    carouselWeights.reduce((a, b) => a + b) -
                8; // CarouselView's default item padding, 4 on each side
            return CarouselView.weighted(
              flexWeights: carouselWeights,
              enableSplash: false,
              controller: CarouselController(initialItem: daysToShowPrior),
              children: List.generate(
                daysToShowPrior + daysToShowFuture,
                    (i) => DateTime.now()
                    .subtract(Duration(days: daysToShowPrior))
                    .add(Duration(days: i)),
              ).map((day) {
                final dayPlans = cookingPlans.where((plan) {
                  if (_deletingPlanIds.contains(plan.id)) return false;
                  final ts = _pendingPlannedFor[plan.id] ?? plan['plannedFor'] as Timestamp;
                  final d = ts.toDate();
                  return d.year == day.year && d.month == day.month && d.day == day.day;
                }).toList()
                  // cookingPlans is Firestore-ordered by plannedFor, but a
                  // pending override isn't reflected there yet, so re-sort by
                  // the effective timestamp to keep the moved card in the
                  // right spot within its new day immediately.
                  ..sort((a, b) {
                    final tsA = _pendingPlannedFor[a.id] ?? a['plannedFor'] as Timestamp;
                    final tsB = _pendingPlannedFor[b.id] ?? b['plannedFor'] as Timestamp;
                    return tsA.compareTo(tsB);
                  });
                final bool isToday = DateTime.now().difference(day).inHours < 1 &&
                    DateTime.now().difference(day).inHours > -1;
                final String dateString = getRelativeDateString(day);
                final String dayKey = '${day.year}-${day.month}-${day.day}';

                // Single DragTarget per day. onAcceptWithDetails computes the
                // insertion index from each plan card's GlobalKey midpoint, so
                // there are no nested DragTargets and no double-fire issues.
                return DragTarget<Object>(
                  onWillAcceptWithDetails: (d) {
                    final data = d.data;
                    return (data is DocumentSnapshot<Map<String, dynamic>> &&
                            ['cooking_plan', 'recipes']
                                .contains(data.reference.parent.id)) ||
                        data is RecipeSuggestion;
                  },
                  onMove: (d) {
                    final idx = _computeInsertIndex(dayPlans, d.offset.dy);
                    if (_hoverDayKey != dayKey || _hoverIndex != idx) {
                      setState(() {
                        _hoverDayKey = dayKey;
                        _hoverIndex = idx;
                      });
                    }
                  },
                  onLeave: (_) {
                    if (_hoverDayKey == dayKey) {
                      setState(() {
                        _hoverDayKey = null;
                        _hoverIndex = -1;
                      });
                    }
                  },
                  onAcceptWithDetails: (d) {
                    final insertIdx = _computeInsertIndex(dayPlans, d.offset.dy);
                    if (_hoverDayKey != null) {
                      final droppedDayKey = _hoverDayKey;
                      setState(() {
                        _hoverDayKey = null;
                        _hoverIndex = -1;
                        _justDroppedDayKeys.add(droppedDayKey!);
                      });
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        if (mounted) {
                          setState(() => _justDroppedDayKeys.remove(droppedDayKey));
                        }
                      });
                    }
                    final data = d.data;
                    if (data is RecipeSuggestion) {
                      handleSuggestionDrop(day, dayPlans, insertIdx, data);
                    } else if (data is DocumentSnapshot<Map<String, dynamic>>) {
                      handleDrop(day, dayPlans, insertIdx, data);
                    }
                  },
                  builder: (context, candidateData, _) {
                    final Color color = candidateData.isNotEmpty
                        ? colorScheme.primaryContainer
                        : colorScheme.brightness == Brightness.dark
                            ? colorScheme.surfaceContainerLow
                            : colorScheme.surfaceContainer;
                    return Container(
                      decoration: BoxDecoration(
                        color: color,
                        gradient: isToday
                            ? LinearGradient(
                          colors: [
                            Color.lerp(color, colorScheme.primary, 0.1)!,
                            color,
                          ],
                          begin: Alignment.centerLeft,
                          end: const Alignment(-0.7, 0),
                        )
                            : null,
                      ),
                      child: Column(
                        children: [
                          Text(
                            dateString,
                            style: Theme.of(context).textTheme.titleMedium,
                            maxLines: 1,
                          ),
                          Expanded(
                            child: SingleChildScrollView(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Column(
                                children: [
                                  for (int i = 0; i < dayPlans.length; i++)
                                    AnimatedPadding(
                                      key: ValueKey(dayPlans[i].id),
                                      duration: _justDroppedDayKeys.contains(dayKey)
                                          ? Duration.zero
                                          : const Duration(milliseconds: 150),
                                      curve: Curves.easeOut,
                                      // Open a gap above this card while a drag
                                      // hovers at its index, so the incoming
                                      // recipe visibly makes room for itself.
                                      padding: EdgeInsets.only(
                                        top: (_hoverDayKey == dayKey &&
                                            _hoverIndex == i)
                                            ? planCardHeight
                                            : 0,
                                      ),
                                      child: Container(
                                        key: _planKey(dayPlans[i].id),
                                        child: LongPressDraggable<
                                            DocumentSnapshot<Map<String, dynamic>>>(
                                          data: dayPlans[i],
                                          onDragStarted: () => setState(() => _isDraggingPlan = true),
                                          onDragEnd: (_) => setState(() => _isDraggingPlan = false),
                                          onDraggableCanceled: (_, __) => setState(() => _isDraggingPlan = false),
                                          feedback: RecipeCard(
                                            recipeId: dayPlans[i]['recipe'],
                                            groupCollection: groupDoc,
                                            data: _recipeDataFor(dayPlans[i]['recipe']),
                                            crossAxisCount: planCrossAxisCount,
                                          ),
                                          childWhenDragging: const SizedBox.shrink(),
                                          child: Stack(
                                            children: [
                                              RecipeOpenContainer(
                                                recipeId: dayPlans[i]['recipe'],
                                                groupId: groupDoc.id,
                                                groupDoc: groupDoc,
                                                access: widget.access,
                                                initialData:
                                                _recipeDataFor(dayPlans[i]['recipe']),
                                                onTagTap: onDetailTagTap,
                                                planRef: dayPlans[i].reference,
                                                planServings: (dayPlans[i].data()
                                                    as Map<String, dynamic>?)?['servings'] as num?,
                                                child: RecipeCard(
                                                  recipeId: dayPlans[i]['recipe'],
                                                  groupCollection: groupDoc,
                                                  data: _recipeDataFor(dayPlans[i]['recipe']),
                                                  cropContent: true,
                                                  restWidth: restDayWidth,
                                                  crossAxisCount: planCrossAxisCount,
                                                ),
                                              ),
                                              if (uploadingRecipeIds.contains(dayPlans[i]['recipe']))
                                                Positioned.fill(
                                                  child: IgnorePointer(
                                                    child: ClipRRect(
                                                      borderRadius: BorderRadius.circular(20),
                                                      child: const ColoredBox(
                                                        color: Colors.black26,
                                                        child: Center(
                                                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                                        ),
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  // Gap shown when the drop position is the end
                                  // of the list.
                                  AnimatedSize(
                                    duration: const Duration(milliseconds: 150),
                                    curve: Curves.easeOut,
                                    child: SizedBox(
                                      height: (_hoverDayKey == dayKey &&
                                          _hoverIndex >= dayPlans.length)
                                          ? planCardHeight
                                          : 0,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          // The planning triggers — Swipe to Plan above the
                          // Smart Meal Planner, sharing one mesh card. Shown
                          // only on the single soonest day at/after today that
                          // has no plan yet (see _triggerDate). Pinned below
                          // the scrollable plan list (not part of it) and sized
                          // like a cropped recipe card so it holds a fixed size
                          // instead of reflowing as the carousel's weighted
                          // widths change while scrolling. Kept mounted (as
                          // invisible) on the previous trigger day for a
                          // moment after the trigger moves, so it fades out
                          // there instead of just vanishing.
                          //
                          // Swipe to Plan uses no AI, so it is not gated on
                          // meal-planner access — a group without it still gets
                          // the swipe half, just without the tile below.
                          if (_plansLoaded &&
                              (_showMealPlannerTile || _showSwipeTile) &&
                              (dayKey == triggerDayKey || dayKey == _fadingTriggerDayKey))
                            PlannerTiles(
                              crossAxisCount: planCrossAxisCount,
                              visible: dayKey == triggerDayKey,
                              showSwipe: _showSwipeTile,
                              showMealPlanner: _showMealPlannerTile,
                              swipeSession: _swipeSession,
                              uid: auth.currentUser?.uid,
                              onTapMealPlanner: () => _openMealPlanFlow(day),
                              onTapSwipe: () => _openSwipeFlow(day),
                            ),
                        ],
                      ),
                    );
                  },
                );
              }).toList(),
            );
            }),
          ),
        ),
        // ── Recipe grid + search bar + delete target ───────────────────────
        Expanded(
          child: Stack(
            children: [
              CustomScrollView(
                controller: _scrollController,
                slivers: [
                  if (showSuggestedRow && suggestionsOnTop)
                    SliverToBoxAdapter(child: suggestedRow),
                  SliverGrid(
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: crossAxisCount),
                    delegate: SliverChildListDelegate([
                      // Own recipes first, then suggestion tiles (public
                      // matches, then AI names when enabled) — prefer what
                      // the group already has over ideas for something new.
                      for (final e in searchedRecipes)
                        if (!adoptingRecipeIds.contains(e.id))
                          _privateRecipeTile(e, crossAxisCount),
                      // Then the search itself as a new, empty recipe: it
                      // can be filled in by hand, or by the AI later on.
                      if (newRecipeName != null)
                        _createEmptyRecipeTile(newRecipeName, crossAxisCount),
                      if (searchQuery.trim().isNotEmpty)
                        for (final s in suggestionTiles)
                          _suggestionGridTile(s, crossAxisCount),
                    ]),
                  ),
                  if (showSuggestedRow && !suggestionsOnTop)
                    SliverPadding(
                      padding: const EdgeInsets.only(top: 8),
                      sliver: SliverToBoxAdapter(child: suggestedRow),
                    ),
                  if (showShareTip)
                    const SliverPadding(
                      padding: EdgeInsets.only(top: 8),
                      sliver: SliverToBoxAdapter(child: ShareTip()),
                    ),
                  SliverToBoxAdapter(child: SizedBox(height: bottomBarClearance)),
                ],
              ),
              // ── Empty state (group has no recipes yet) ──────────────────
              // A full-bleed overlay rather than a sliver: it needs the exact
              // same coordinate space as the search bar/+ button below (see
              // EmptyRecipesState) so its arrows can reliably point at
              // them regardless of how much the suggested row above pushes
              // the (empty) grid sliver around.
              if (showEmptyRecipesState)
                Positioned.fill(
                  child: EmptyRecipesState(
                    access: widget.access,
                    groupId: widget.groupId,
                    plusButtonKey: _plusButtonKey,
                    topInset: showSuggestedRow && suggestionsOnTop
                        ? suggestedTopOffset + 16
                        : 24,
                  ),
                ),
              // ── Search bar ─────────────────────────────────────────────
              Align(
                alignment: Alignment.bottomCenter,
                child: AnimatedPadding(
                  duration: const Duration(milliseconds: 300),
                  curve: Curves.easeOut,
                  padding: keyboardVisible
                      ? EdgeInsets.zero
                      : const EdgeInsets.fromLTRB(12, 4, 12, 8),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 300),
                          curve: Curves.easeOut,
                          clipBehavior: Clip.antiAlias,
                          decoration: BoxDecoration(
                            borderRadius: keyboardVisible
                                ? const BorderRadius.only(
                                    topLeft: Radius.circular(16))
                                : BorderRadius.circular(28),
                          ),
                          child: SearchBar(
                          shape: const WidgetStatePropertyAll(
                            RoundedRectangleBorder(),
                          ),
                          controller: _searchController,
                          hintText: l10n.recipeSearchHint,
                          leading: Padding(
                            padding: const EdgeInsets.only(left: 8),
                            child: Icon(Icons.search,
                                color: colorScheme.onSurfaceVariant),
                          ),
                          onChanged: (value) {
                            final wasEmpty = searchQuery.trim().isEmpty;
                            final isEmptyNow = value.trim().isEmpty;
                            searchQuery = value;
                            widget.controller?.hasSearch.value = !isEmptyNow;
                            // Widen the loaded recipe window to the whole group while
                            // searching, so search isn't limited to whatever page had
                            // already been scrolled into view; revert once cleared.
                            if (wasEmpty && !isEmptyNow && !_searchActive) {
                              _searchActive = true;
                              _subscribeRecipes();
                            } else if (!wasEmpty && isEmptyNow && _searchActive) {
                              _searchActive = false;
                              _subscribeRecipes();
                            }
                            generateSearchedRecipes();
                            onSearchChangedAi(value);
                            if (wasEmpty && value.trim().isNotEmpty && _scrollController.hasClients) {
                              _scrollController.jumpTo(0);
                            }
                          },
                          trailing: [
                            if (suggestionsLoading && searchQuery.trim().isNotEmpty)
                              const SizedBox(
                                width: 20,
                                height: 20,
                                child: CupertinoActivityIndicator(),
                              ),
                            if (searchQuery.isNotEmpty)
                              IconButton(
                                onPressed: _clearSearch,
                                icon: const Icon(Icons.close),
                              ),
                          ],
                          ),
                        ),
                      ),
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        curve: Curves.easeOut,
                        alignment: Alignment.center,
                        width: keyboardVisible ? 1 : 8,
                        height: 56,
                        color: keyboardVisible
                            ? colorScheme.surfaceContainerHigh
                            : Colors.transparent,
                        child: AnimatedOpacity(
                          duration: const Duration(milliseconds: 300),
                          opacity: keyboardVisible ? 1 : 0,
                          child: Container(
                            width: 1,
                            height: 32,
                            color: colorScheme.outlineVariant,
                          ),
                        ),
                      ),
                      AnimatedContainer(
                        key: _plusButtonKey,
                        duration: const Duration(milliseconds: 300),
                        curve: Curves.easeOut,
                        clipBehavior: Clip.antiAlias,
                        height: 56,
                        decoration: BoxDecoration(
                          color: linkReady ? colorScheme.primary : colorScheme.surfaceContainerHigh,
                          borderRadius: keyboardVisible
                              ? const BorderRadius.only(
                                  topRight: Radius.circular(16))
                              : BorderRadius.circular(28),
                        ),
                        child: Material(
                          type: MaterialType.transparency,
                          child: InkWell(
                            onTap: openCreateMenu,
                            // With the keyboard closed it says what it does;
                            // while typing it folds into the round + so the
                            // search gets the width.
                            child: TweenAnimationBuilder<double>(
                              tween: Tween(end: keyboardVisible ? 0 : 1),
                              duration: const Duration(milliseconds: 300),
                              curve: Curves.easeOut,
                              builder: (context, t, _) => AnimatedPadding(
                                duration: const Duration(milliseconds: 300),
                                curve: Curves.easeOut,
                                // A little wider with a link, so it stands out.
                                padding: EdgeInsets.only(
                                    left: linkReady ? 22 : 16, right: (linkReady ? 22 : 16) + 4 * t),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    AnimatedSwitcher(
                                      duration: const Duration(milliseconds: 200),
                                      transitionBuilder: (child, animation) =>
                                          ScaleTransition(scale: animation, child: child),
                                      child: Icon(
                                        linkReady ? Icons.public : Icons.add,
                                        key: ValueKey(linkReady),
                                        color: linkReady ? colorScheme.onPrimary : colorScheme.onSurfaceVariant,
                                      ),
                                    ),
                                    ClipRect(
                                      child: Align(
                                        alignment: AlignmentDirectional.centerStart,
                                        widthFactor: t,
                                        child: Opacity(
                                          opacity: t,
                                          child: Padding(
                                            padding: const EdgeInsets.only(left: 8),
                                            child: Text(
                                              linkReady ? l10n.recipeAddFromLink : l10n.recipeAddButton,
                                              maxLines: 1,
                                              // The search bar's own text style, so the
                                              // two read as one row.
                                              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                                                  color: linkReady
                                                      ? colorScheme.onPrimary
                                                      : colorScheme.onSurfaceVariant),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              // ── Delete target (topmost when dragging a plan) ───────────
              if (_isDraggingPlan)
                DragTarget<Object>(
                  builder: (context, candidateData, _) {
                    final hovering = candidateData.isNotEmpty;
                    return Container(
                      margin: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        color: hovering
                            ? colorScheme.errorContainer.withAlpha(200)
                            : colorScheme.errorContainer.withAlpha(60),
                        border: hovering
                            ? null
                            : Border.all(color: colorScheme.error, width: 2),
                      ),
                      child: Center(
                        child: Icon(Icons.delete_outline,
                            size: 128,
                            color: hovering ? colorScheme.onErrorContainer : colorScheme.error),
                      ),
                    );
                  },
                  onWillAcceptWithDetails: (d) =>
                      d.data is DocumentSnapshot<Map<String, dynamic>> &&
                      (d.data as DocumentSnapshot).reference.parent.id == 'cooking_plan',
                  onAcceptWithDetails: (d) {
                    final data = d.data;
                    if (data is DocumentSnapshot<Map<String, dynamic>> &&
                        data.reference.parent.id == 'cooking_plan') {
                      _removePlan(data.reference);
                    }
                  },
                ),
              // ── Save-to-recipes target (topmost when dragging a suggestion) ──
              if (_isDraggingSuggestion)
                Positioned(
                  top: suggestedTopOffset + 4,
                  left: 4,
                  right: 4,
                  bottom: 4,
                  child: DragTarget<RecipeSuggestion>(
                    builder: (context, candidateData, _) {
                      final hovering = candidateData.isNotEmpty;
                      return Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          color: hovering
                              ? Colors.green.withAlpha(200)
                              : Colors.green.withAlpha(40),
                          border: hovering
                              ? null
                              : Border.all(color: Colors.green, width: 2),
                        ),
                        child: Center(
                          child: Icon(Icons.bookmark_add,
                              size: 128,
                              color: hovering ? Colors.white : Colors.green),
                        ),
                      );
                    },
                    onWillAcceptWithDetails: (_) => true,
                    onAcceptWithDetails: (d) => handleSuggestionSave(d.data),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
