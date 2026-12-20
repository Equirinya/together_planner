import 'dart:async';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:couple_planner/features/recipes/pages/recipe_page.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:system_theme/system_theme.dart';
import 'package:couple_planner/firebase_options.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:device_info_plus/device_info_plus.dart';

import 'package:app_links/app_links.dart';
import 'package:receive_sharing_intent/receive_sharing_intent.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:quick_actions/quick_actions.dart';

import 'package:couple_planner/features/recipes/pages/recipe_detail.dart';
import 'package:couple_planner/features/recipes/pages/swipe_to_plan_flow.dart';
import 'package:couple_planner/features/recipes/services/recipe_photos.dart';
import 'package:couple_planner/features/groups/invite_links.dart';
import 'package:couple_planner/features/auth/pages/onboarding_page.dart';
import 'package:couple_planner/features/shopping_list/pages/shopping_list_page.dart';
import 'package:couple_planner/features/money/pages/money_page.dart';
import 'package:couple_planner/features/groups/pages/join_group_page.dart';
import 'package:couple_planner/features/groups/pages/group_overview_page.dart';
import 'package:couple_planner/features/groups/pages/create_group_page.dart';
import 'package:couple_planner/features/groups/widgets/group_quick_switch.dart';
import 'package:couple_planner/features/groups/group_switch_education.dart';
import 'package:couple_planner/features/settings/pages/settings_page.dart';
import 'package:couple_planner/features/settings/pages/profile_page.dart';
import 'package:couple_planner/features/settings/pages/notification_info_page.dart';
import 'package:couple_planner/features/settings/notification_feature_settings.dart';
import 'package:couple_planner/core/language.dart';
import 'package:couple_planner/l10n/app_localizations.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:couple_planner/core/push_token_service.dart';
import 'package:couple_planner/core/restart_widget.dart';
import 'package:couple_planner/core/version_gate.dart';
import 'package:couple_planner/features/settings/ai_feature_settings.dart';
import 'package:couple_planner/features/settings/recipe_feature_settings.dart';
import 'package:couple_planner/core/animated_background.dart';
import 'package:couple_planner/features/ai/ai_access.dart';
import 'package:couple_planner/features/siri/siri_service.dart';
import 'package:couple_planner/features/shopping_list/services/add_item_by_name.dart';
import 'package:couple_planner/core/firebase.dart';

// ---------------------------------------------------------------------------
// Feature registry
// ---------------------------------------------------------------------------

/// All features the app knows about, in canonical display order.
/// The group document may reorder / subset this list via `enabledFeatures`.
const _allFeatures = ['shopping_list', 'recipes', 'todos', 'money'];

/// Default set shown when a group document has no `enabledFeatures` field.
const _defaultEnabledFeatures = ['shopping_list', 'recipes'];

const _featureIcons = <String, IconData>{
  'shopping_list': Icons.shopping_bag,
  'recipes': Icons.restaurant_menu,
  'todos': Icons.checklist,
  'money': Icons.account_balance_wallet,
};

// ---------------------------------------------------------------------------

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  SystemTheme.fallbackColor = const Color(0xFF2E7D5B);

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  firestore.settings = const Settings(persistenceEnabled: true, cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED);
  await LanguageService.instance.load();
  await initializeDateFormatting();
  await AiFeatureSettings.load();
  await RecipeFeatureSettings.load();
  await NotificationFeatureSettings.load();
  // Subscribed before the first frame: a Siri phrase or Shortcuts action can be
  // what launched the app, and its payload is delivered as soon as the plugin
  // registers. The service buffers it until HomePage installs a handler.
  SiriService.instance.start();
  runApp(const RestartWidget(child: MyApp()));
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  @override
  void initState() {
    super.initState();
    SystemTheme.accentColor.load().then((_) {
      if (mounted) setState(() {});
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      // The app follows LanguageService, not the OS locale list: the user can
      // override the device language in Settings.
      locale: Locale(appLanguageFor(LanguageService.instance.code.value)),
      supportedLocales: [for (final code in kAppLanguages) Locale(code)],
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      theme: buildAppTheme(SystemTheme.accentColor.accent, Brightness.light),
      darkTheme: buildAppTheme(SystemTheme.accentColor.dark, Brightness.dark),
      // Wraps the whole app: an installed version below
      // `config/app.minRequiredVersion` never reaches HomePage.
      home: const VersionGate(child: HomePage()),
    );
  }
}

/// Expressive Material You theme: green-seeded tonal palette with soft, rounded
/// surfaces. Pages keep using default widgets, so the feel is set here once.
ThemeData buildAppTheme(Color seed, Brightness brightness) {
  final scheme = ColorScheme.fromSeed(seedColor: seed, brightness: brightness);
  // Light mode reads brightest on the top surface tone; dark keeps the dim one.
  final Color background =
      brightness == Brightness.dark ? scheme.surfaceDim : scheme.surfaceBright;

  return ThemeData(
    colorScheme: scheme,
    scaffoldBackgroundColor: background,
    splashFactory: InkSparkle.splashFactory,
    cardTheme: CardThemeData(
      elevation: 0,
      color: scheme.surfaceContainerLow,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
    ),
    appBarTheme: AppBarThemeData(
      centerTitle: true,
      backgroundColor: background,
      surfaceTintColor: scheme.surfaceTint,
      scrolledUnderElevation: 3,
    ),
    navigationBarTheme: NavigationBarThemeData(
      elevation: 0,
      backgroundColor: scheme.surfaceContainer,
      indicatorColor: scheme.primaryContainer,
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    ),
    chipTheme: ChipThemeData(
      side: BorderSide.none,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: scheme.surfaceContainerHighest,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide.none,
      ),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      showDragHandle: true,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
  );
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _selectedIndex = 0;
  // Tabs are built the first time they are shown, so startup only builds the
  // one on screen. A few seconds later the others are built in the background,
  // one at a time, so switching to them later is instant. Keyed by feature
  // (not index) because the enabled features can change.
  final Set<String> _builtTabs = {};
  Timer? _buildTabsTimer;

  void _buildNextTab() {
    _buildTabsTimer = null;
    if (!mounted) return;
    final next = _enabledFeatures.where((k) => !_builtTabs.contains(k)).firstOrNull;
    if (next == null) return;
    setState(() => _builtTabs.add(next));
    _buildTabsTimer = Timer(const Duration(seconds: 2), _buildNextTab);
  }
  final RecipePageController _recipePageController = RecipePageController();
  String? _selectedGroup;
  String? _cachedGroupId;
  bool _groupDocReady = false;

  // ── deep links (invite links) ──────────────────────────────────────────────
  final AppLinks _appLinks = AppLinks();
  StreamSubscription<Uri>? _linkSub;

  // ── shared recipe links (from other apps' share sheet) ─────────────────────
  StreamSubscription<List<SharedMediaFile>>? _shareSub;
  static final RegExp _urlRe = RegExp(r'https?://\S+', caseSensitive: false);

  /// A recipe URL shared before the group/AI were ready (e.g. cold start), held
  /// in memory and replayed once the group document loads.
  String? _pendingSharedUrl;

  /// Recipe images shared before the group/AI were ready (e.g. cold start),
  /// held in memory (already encoded) and replayed once the group document
  /// loads. All of them belong to one recipe.
  List<Map<String, String>>? _pendingSharedImages;

  /// A single-recipe share link tapped before a group was ready (e.g. cold
  /// start), held in memory and replayed once the group document loads.
  ({String groupId, String recipeId})? _pendingSharedRecipe;

  /// A public-recipe share link tapped before a group was ready, held in memory
  /// and replayed once the group document loads.
  String? _pendingPublicRecipe;

  /// Whether the instant shimmering placeholder for a pending shared link is
  /// currently on screen, awaiting the real [RecipeDetailPage] to replace it.
  bool _shareSkeletonShown = false;

  /// De-dupes the near-simultaneous double delivery that
  /// [ReceiveSharingIntent] emits on a cold launch — `getInitialMedia()` and
  /// the media stream both fire for the same shared payload. Holds a signature
  /// of the last handled item and when it was handled; an identical payload
  /// seen within [_shareDedupWindow] is treated as that echo and dropped.
  String? _lastSharedSignature;
  DateTime? _lastSharedAt;
  static const Duration _shareDedupWindow = Duration(seconds: 5);

  /// An invite tapped while signed-out, held until the account exists so we can
  /// open the join screen right after onboarding.
  ({String groupId, String inviteId})? _pendingInvite;

  /// Whether the onboarding flow is currently on screen. Guards against
  /// restarting it (and wiping what the user already entered) when something
  /// else — typically an invite link — asks for onboarding again.
  bool _onboardingVisible = false;

  /// Join mode for the onboarding flow. Flipping this tells a *running*
  /// onboarding that an invite arrived, instead of replacing it.
  final ValueNotifier<bool> _onboardingJoinMode = ValueNotifier<bool>(false);

  // ── session ────────────────────────────────────────────────────────────────
  StreamSubscription<User?>? _authStateSub;
  bool _wasAuthed = false;

  // ── push notifications (FCM token) ──────────────────────────────────────────
  StreamSubscription<String>? _fcmTokenSub;

  /// Guards the notification priming check so it runs at most once per app
  /// session. This is what makes the prompt appear only on a *startup* where the
  /// user is already in a multi-member group — never the moment someone joins
  /// while the app is open (that snapshot is ignored until the next launch).
  bool _notifPrimingChecked = false;

  final db = firestore;

  // ── invite / group membership stream ──────────────────────────────────────
  Stream<QuerySnapshot<Map<String, dynamic>>>? _groupsStream;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _groupListener;

  List<QueryDocumentSnapshot<Map<String, dynamic>>>? acceptedGroups;

  // ── group-document stream (features + default page) ────────────────────────
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _groupDocListener;

  /// Ordered list of feature keys that are enabled for the current group.
  List<String> _enabledFeatures = List.of(_defaultEnabledFeatures);

  /// Feature key the group wants shown on launch (may be null → first feature).
  String? _groupDefaultPage;

  /// Whether a group's tabs have been shown since launch (or sign-in). The
  /// group's default page only picks the tab before that; afterwards, switching
  /// groups or an update to the group keeps the tab you are on.
  bool _tabChosen = false;

  /// Per-user AI tier and monthly usage, read from the user document.
  Map<String, dynamic>? _userDocData;

  /// Whether the current group has the smart meal planner unlocked by a
  /// Smart-or-higher member (denormalized `mealPlannerUnlocked` on the group).
  bool _mealPlannerUnlocked = false;

  /// Combined AI entitlement for the current user + selected group. Drives which
  /// AI affordances the UI offers; every call is re-verified server-side.
  AiAccess get _aiAccess => AiAccess.fromUserData(
        _userDocData,
        mealPlannerGroupUnlocked: _mealPlannerUnlocked,
      );

  /// Server-set profile flag granting ingredient editing (admin tab).
  bool _canEditIngredients = false;

  /// Server-set profile flag granting public recipe deletion.
  bool _canEditPublicRecipes = false;

  /// Server-set profile flag granting access to the AI usage overview page.
  bool _viewAIUsage = false;

  // ── home screen shortcuts (Android App Shortcuts / iOS Quick Actions) ──────
  final QuickActions _quickActions = const QuickActions();

  /// Cached {name, enabledFeatures} per group id, so shortcuts can be built
  /// for every group the user belongs to, not just the selected one.
  final Map<String, ({String name, List<String> enabledFeatures})> _groupInfoCache = {};

  /// Feature to jump to once a shortcut's target group finishes loading.
  String? _pendingShortcutFeature;

  // ── Siri / Shortcuts ───────────────────────────────────────────────────────

  /// An intent payload that arrived before a group was ready (the usual case
  /// for "Hey Siri, add milk" on a cold start), held in memory and replayed
  /// once the group document loads — same pattern as the shared-link fields
  /// above. Only the latest is kept.
  String? _pendingSiriPayload;

  /// Signature of the shortcut list last pushed to the OS, so unchanged
  /// lists aren't re-registered and don't disturb the launcher's ordering.
  List<String>? _lastShortcutSignature;

  // ---------------------------------------------------------------------------
  // Init / dispose
  // ---------------------------------------------------------------------------

  @override
  void initState() {
    super.initState();
    _restoreCachedGroup();
    _testUserLoggedIn();
    _initDeepLinks();
    _initNotificationTaps();
    _watchSession();
    _listenForTokenRefresh();
    _quickActions.initialize(_handleQuickAction);
    // start() is idempotent and already ran in main(); repeated here because
    // RestartWidget tears this state down and rebuilds it, which disposes the
    // subscription without main() running again.
    SiriService.instance.start();
    SiriService.instance.setHandler(_handleSiriPayload);
    LanguageService.instance.code.addListener(_persistLanguage);
  }

  /// Mirror the effective language to the user document so the backend can use
  /// it for future operations. No-op while signed out.
  void _persistLanguage() {
    final uid = auth.currentUser?.uid;
    if (uid == null) return;
    db.collection('users').doc(uid).update({'language': LanguageService.instance.code.value}).catchError((error) {
      if (kDebugMode) print('Failed to persist language: $error');
    });
  }

  /// Returns the device's FCM token **only if** notification permission has
  /// already been granted, without ever prompting the user. The permission
  /// request itself lives behind the priming screen ([NotificationInfoPage],
  /// shown from [_maybeShowNotificationPriming] or from App Settings) so it
  /// no longer fires on every cold start.
  Future<String?> _fetchFcmToken() async {
    if (!await PushTokenService.isAuthorized()) return null;
    return PushTokenService.fetchToken();
  }

  /// Decides whether to show the notification priming/info screen on this
  /// startup. It appears only when: the user is in a group with more than one
  /// member, the OS permission is still undecided, and they haven't dismissed
  /// the priming before. Runs at most once per session (see [_notifPrimingChecked]),
  /// so a group crossing into "more than one member" while the app is open is
  /// intentionally deferred to the next launch. If the user grants permission,
  /// the FCM token is fetched and stored.
  Future<void> _maybeShowNotificationPriming(List<String> groupIds) async {
    if (_notifPrimingChecked) return;
    if (!(Platform.isAndroid || Platform.isIOS)) return;
    if (groupIds.isEmpty) return;
    _notifPrimingChecked = true;

    // Only prompt while the OS decision is still pending.
    try {
      final current = await FirebaseMessaging.instance.getNotificationSettings();
      if (current.authorizationStatus != AuthorizationStatus.notDetermined) return;
    } catch (_) {
      return;
    }

    // Respect an earlier dismissal so we don't nag on every launch.
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool('notif_priming_dismissed') ?? false) return;

    if (!await _isInMultiMemberGroup(groupIds)) return;

    if (!mounted) return;
    final granted = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const NotificationInfoPage()),
    );
    if (granted == true) {
      await PushTokenService.storeForCurrentUser();
    } else {
      await prefs.setBool('notif_priming_dismissed', true);
    }
  }

  /// Whether any of [groupIds] has more than one active member — i.e. the user
  /// actually shares a group with someone. Short-circuits on the first match.
  Future<bool> _isInMultiMemberGroup(List<String> groupIds) async {
    for (final id in groupIds) {
      try {
        final snap = await db.collection('groups').doc(id).collection('members').get();
        final active = snap.docs.where((d) => d.data()['status'] != 'left').length;
        if (active > 1) return true;
      } catch (_) {
        // Ignore unreadable groups and keep checking the rest.
      }
    }
    return false;
  }

  /// Keep the stored FCM token in sync if it rotates while the app is
  /// running. No-op while signed out.
  void _listenForTokenRefresh() {
    _fcmTokenSub = FirebaseMessaging.instance.onTokenRefresh.listen((token) {
      final uid = auth.currentUser?.uid;
      if (uid == null) return;
      PushTokenService.register(uid, token);
    });
  }

  /// Opens the screen a tapped notification points at.
  ///
  /// Covers both entry points: a tap that launched the app cold
  /// ([FirebaseMessaging.getInitialMessage]) and one that resumed it from the
  /// background ([FirebaseMessaging.onMessageOpenedApp]). A notification that
  /// arrives while the app is already in the foreground is deliberately not
  /// handled — yanking someone out of what they're doing is worse than letting
  /// them find it themselves.
  Future<void> _initNotificationTaps() async {
    FirebaseMessaging.onMessageOpenedApp.listen(_handleNotificationTap);
    try {
      final initial = await FirebaseMessaging.instance.getInitialMessage();
      if (initial != null) _handleNotificationTap(initial);
    } catch (_) {}
  }

  void _handleNotificationTap(RemoteMessage message) {
    final data = message.data;
    final type = data['type']?.toString() ?? '';
    // Pushes about a whole list open that list's tab.
    final tab = switch (type) {
      'money_entry' => 'money',
      'shopping_list' => 'shopping_list',
      'cooking_plan' => 'recipes',
      _ => null,
    };
    if (tab != null) {
      final groupId = data['groupId']?.toString() ?? '';
      if (groupId.isNotEmpty) _handleQuickAction('group:$groupId:$tab');
      return;
    }
    if (!type.startsWith('swipe_')) return;
    final groupId = data['groupId']?.toString();
    final sessionId = data['sessionId']?.toString();
    if (groupId == null || sessionId == null || groupId.isEmpty || sessionId.isEmpty) {
      return;
    }

    // Make sure the notification's group is the active one before opening its
    // session — otherwise the plan would land in whichever group happened to be
    // selected.
    if (_selectedGroup != groupId) _selectGroup(groupId);

    // Deferred to after the frame so this works identically whether it came
    // from a cold start (still building the first frame) or a resume.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => SwipeToPlanFlow(
            groupDoc: db.collection('groups').doc(groupId),
            sessionId: sessionId,
          ),
        ),
      );
    });
  }

  /// Detect a mid-session logout (token revoked — e.g. password changed
  /// elsewhere or the account was disabled) and route back to sign in.
  void _watchSession() {
    _authStateSub = auth.authStateChanges().listen((user) {
      final isAuthed = user != null;
      if (_wasAuthed && !isAuthed && mounted) {
        // Drop the previous account's group before routing to sign in, so a
        // subsequent login can't inherit it.
        _clearGroupState().then((_) {
          if (mounted) _testUserLoggedIn();
        });
      }
      _wasAuthed = isAuthed;
    });
  }

  /// Listen for invite links (initial launch + while running) and open the
  /// join screen. Also listen for recipe links shared from other apps.
  Future<void> _initDeepLinks() async {
    _linkSub = _appLinks.uriLinkStream.listen(_handleUri, onError: (_) {});
    try {
      final initial = await _appLinks.getInitialLink();
      if (initial != null) _handleUri(initial);
    } catch (_) {}

    // A recipe link shared into the app via the OS share sheet.
    _shareSub = ReceiveSharingIntent.instance
        .getMediaStream()
        .listen(_handleSharedMedia, onError: (_) {});
    try {
      final initialShare = await ReceiveSharingIntent.instance.getInitialMedia();
      _handleSharedMedia(initialShare);
      ReceiveSharingIntent.instance.reset();
    } catch (_) {}
  }

  /// Extracts a URL or an image from a shared payload and starts a recipe
  /// from it.
  void _handleSharedMedia(List<SharedMediaFile> shared) {
    if (shared.isEmpty || !mounted) return;
    // Several images shared at once are pages/views of ONE recipe, so they all
    // go into a single generation (capped, like the in-app picker).
    final imageFiles = shared
        .where((f) => f.type == SharedMediaType.image)
        .take(maxRecipePhotos)
        .toList();
    if (imageFiles.isNotEmpty) {
      if (_isDuplicateShare(
          'image:${imageFiles.map((f) => f.path).join('|')}')) {
        return;
      }
      _openRecipeFromImages(imageFiles);
      return;
    }
    for (final file in shared) {
      final url = _urlRe.firstMatch(file.path)?.group(0);
      if (url != null) {
        if (_isDuplicateShare('url:$url')) return;
        _openRecipeFromUrl(url);
        return;
      }
    }
  }

  /// True when [signature] matches the shared payload handled within the last
  /// [_shareDedupWindow] — the duplicate half of receive_sharing_intent's
  /// cold-start double delivery. Records the signature/time as a side effect,
  /// so the first delivery passes and its immediate echo is dropped. Runs
  /// synchronously before any await, so the two near-simultaneous calls can't
  /// both slip through. The replay of a pending cold-start share calls
  /// [_openRecipeFromUrl] directly (not this), so it is never blocked here.
  bool _isDuplicateShare(String signature) {
    final now = DateTime.now();
    final isDup = _lastSharedSignature == signature &&
        _lastSharedAt != null &&
        now.difference(_lastSharedAt!) < _shareDedupWindow;
    _lastSharedSignature = signature;
    _lastSharedAt = now;
    return isDup;
  }

  /// Creates a recipe in the active group from a shared link and opens it in
  /// generating mode while the backend fills it in. Requires a signed-in user,
  /// a selected group, and a plan that allows recipe generation.
  Future<void> _openRecipeFromUrl(String url) async {
    if (!mounted) return;
    // A shared single-recipe link opens the preview flow, not the URL importer.
    final publicRecipe = parsePublicRecipeShareUri(Uri.parse(url));
    if (publicRecipe != null) {
      _openPublicRecipe(publicRecipe);
      return;
    }
    final sharedRecipe = parseRecipeShareUri(Uri.parse(url));
    if (sharedRecipe != null) {
      _openSharedRecipe(sharedRecipe.groupId, sharedRecipe.recipeId);
      return;
    }
    // Show the shimmering placeholder immediately so something appears on
    // screen the moment the link arrives, even before we know the doc id.
    // Not while signed out: it would cover onboarding, and the share is
    // replayed once a group has loaded.
    if (!_shareSkeletonShown && auth.currentUser != null) {
      _shareSkeletonShown = true;
      Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => const RecipeDetailSkeleton(),
      ));
    }
    final uid = auth.currentUser?.uid;
    if (_selectedGroup == null || !_aiAccess.canGenerateRecipes || uid == null) {
      // Not ready yet (cold start): remember it and replay once the group loads.
      _pendingSharedUrl = url;
      return;
    }
    final recipes = db.collection('groups').doc(_selectedGroup).collection('recipes');
    // Already imported this link? Open the existing recipe instead of creating a
    // duplicate and regenerating. Mirrors the in-app create flow's
    // `_findRecipeIdByUrl` guard and also collapses a duplicate share delivery
    // whose first half already created the doc (the server's own attribution
    // dedup would otherwise delete this fresh doc out from under the live page,
    // leaving it shimmering forever).
    final existing =
        await recipes.where('attribution', isEqualTo: url).limit(1).get();
    if (!mounted) return;
    if (existing.docs.isNotEmpty) {
      _shareSkeletonShown = false;
      Navigator.of(context).pushReplacement(MaterialPageRoute(
        builder: (_) => RecipeDetailPage(
          groupId: _selectedGroup!,
          recipeId: existing.docs.first.id,
          access: _aiAccess,
        ),
      ));
      return;
    }
    final ref = await recipes.add({
      'name': '',
      'description': '',
      'creator': uid,
      'createdAt': FieldValue.serverTimestamp(),
      'lastUsedAt': null,
      'preparationTime': 0,
      'time': 0,
      'servings': 2,
      'tags': <String>[],
      'images': <String>[],
      'steps': <String>[],
      'attribution': url,
    });
    if (!mounted) return;
    _shareSkeletonShown = false;
    Navigator.of(context).pushReplacement(MaterialPageRoute(
      builder: (_) => RecipeDetailPage(
        groupId: _selectedGroup!,
        recipeId: ref.id,
        access: _aiAccess,
        generating: true,
        initialData: {
          'name': '',
          'description': '',
          'images': const <String>[],
          'steps': const <String>[],
          'tags': const <String>[],
          'servings': 2,
          'time': 0,
          'preparationTime': 0,
          'attribution': url,
        },
      ),
    ));
    FirebaseFunctions.instanceFor(region: 'europe-west1')
        .httpsCallable('recipes-generateRecipeStaged',
            options: HttpsCallableOptions(timeout: kRecipeGenerationTimeout))
        .call(<String, dynamic>{
      'groupId': _selectedGroup,
      'recipeId': ref.id,
      'source': 'url',
      'url': url,
      'lang': LanguageService.instance.code.value,
    }).ignore();
  }

  /// Reads the shared image files (all pages/views of one recipe) and starts a
  /// single recipe from them. Files that can't be read are skipped.
  Future<void> _openRecipeFromImages(List<SharedMediaFile> files) async {
    if (!mounted) return;
    final images = <Map<String, String>>[];
    for (final file in files) {
      try {
        images.add(await encodeSharedRecipePhoto(
          await File(file.path).readAsBytes(),
          file.mimeType,
        ));
      } catch (_) {
        // Unreadable file: keep whatever else was shared.
      }
    }
    if (images.isEmpty) return;
    await _openRecipeFromImagePayloads(images);
  }

  /// Creates a recipe in the active group from shared images and opens it in
  /// generating mode while the backend fills it in, via the same
  /// `generateRecipeStaged` photo flow used when picking photos from the
  /// create menu. Requires a signed-in user, a selected group, and a plan that
  /// allows recipe generation.
  Future<void> _openRecipeFromImagePayloads(
      List<Map<String, String>> images) async {
    if (!mounted) return;
    // Show the shimmering placeholder immediately so something appears on
    // screen the moment the image arrives, even before we know the doc id.
    // Not while signed out: it would cover onboarding, and the share is
    // replayed once a group has loaded.
    if (!_shareSkeletonShown && auth.currentUser != null) {
      _shareSkeletonShown = true;
      Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => const RecipeDetailSkeleton(),
      ));
    }
    final uid = auth.currentUser?.uid;
    if (_selectedGroup == null || !_aiAccess.canGenerateRecipes || uid == null) {
      // Not ready yet (cold start): remember it and replay once the group loads.
      _pendingSharedImages = images;
      return;
    }
    final recipes = db.collection('groups').doc(_selectedGroup).collection('recipes');
    final ref = await recipes.add({
      'name': '',
      'description': '',
      'creator': uid,
      'createdAt': FieldValue.serverTimestamp(),
      'lastUsedAt': null,
      'preparationTime': 0,
      'time': 0,
      'servings': 2,
      'tags': <String>[],
      'images': <String>[],
      'steps': <String>[],
    });
    if (!mounted) return;
    _shareSkeletonShown = false;
    Navigator.of(context).pushReplacement(MaterialPageRoute(
      builder: (_) => RecipeDetailPage(
        groupId: _selectedGroup!,
        recipeId: ref.id,
        access: _aiAccess,
        generating: true,
        initialData: {
          'name': '',
          'description': '',
          'images': const <String>[],
          'steps': const <String>[],
          'tags': const <String>[],
          'servings': 2,
          'time': 0,
          'preparationTime': 0,
        },
      ),
    ));
    FirebaseFunctions.instanceFor(region: 'europe-west1')
        .httpsCallable('recipes-generateRecipeStaged',
            options: HttpsCallableOptions(timeout: kRecipeGenerationTimeout))
        .call(<String, dynamic>{
      'groupId': _selectedGroup,
      'recipeId': ref.id,
      'source': 'photo',
      'images': images,
      'lang': LanguageService.instance.code.value,
    }).ignore();
  }

  void _handleUri(Uri uri) {
    // A single-recipe share link opens a read-only preview with a "save in own
    // recipes" button, before the invite/import fallbacks below.
    final publicRecipe = parsePublicRecipeShareUri(uri);
    if (publicRecipe != null) {
      _openPublicRecipe(publicRecipe);
      return;
    }
    final sharedRecipe = parseRecipeShareUri(uri);
    if (sharedRecipe != null) {
      _openSharedRecipe(sharedRecipe.groupId, sharedRecipe.recipeId);
      return;
    }
    final invite = parseInviteUri(uri);
    if (invite == null) {
      // Not an invite — a shared/opened http(s) link becomes a recipe.
      if (uri.scheme == 'http' || uri.scheme == 'https') {
        _openRecipeFromUrl(uri.toString());
      }
      return;
    }
    if (!mounted) return;
    if (auth.currentUser == null) {
      // Not signed in yet: remember the invite and switch onboarding into join
      // mode (no group creation). The join screen opens automatically once the
      // account exists (see _testUserLoggedIn). If onboarding is already
      // running, it switches over in place — the user keeps their progress.
      _pendingInvite = invite;
      _onboardingJoinMode.value = true;
      _openOnboarding();
    } else if (_onboardingVisible) {
      // The account exists but onboarding is still on screen — the usual case
      // is someone who signed up and stopped on the final "invite a partner"
      // step before opening a link they were sent. Hand the invite to the
      // flow so it closes itself; _testUserLoggedIn then opens the join
      // screen, leaving the user on the home page afterwards rather than back
      // inside onboarding.
      _pendingInvite = invite;
      _onboardingJoinMode.value = true;
    } else {
      _openJoinPage(invite);
    }
  }

  /// Opens a single shared recipe. If the recipe belongs to the active group it
  /// opens normally; otherwise it opens as a read-only preview offering to save
  /// it into the active group's own recipes. Held until a group is ready if
  /// tapped during a cold start.
  void _openSharedRecipe(String sourceGroupId, String recipeId) {
    if (!mounted) return;
    if (_selectedGroup == null || !_groupDocReady) {
      _pendingSharedRecipe = (groupId: sourceGroupId, recipeId: recipeId);
      return;
    }
    if (sourceGroupId == _selectedGroup) {
      Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => RecipeDetailPage(
          groupId: sourceGroupId,
          recipeId: recipeId,
          access: _aiAccess,
        ),
      ));
      return;
    }
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => RecipeDetailPage(
        groupId: _selectedGroup!,
        recipeId: recipeId,
        sharedSourceGroupId: sourceGroupId,
      ),
    ));
  }

  /// Opens a shared public recipe as a read-only preview offering to save it
  /// into the active group's own recipes. Held until a group is ready if tapped
  /// during a cold start.
  void _openPublicRecipe(String publicId) {
    if (!mounted) return;
    if (_selectedGroup == null || !_groupDocReady) {
      _pendingPublicRecipe = publicId;
      return;
    }
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => RecipeDetailPage(
        groupId: _selectedGroup!,
        recipeId: '',
        access: _aiAccess,
        publicRecipeId: publicId,
        canEditPublicRecipes: _canEditPublicRecipes,
      ),
    ));
  }

  void _openJoinPage(({String groupId, String inviteId}) invite) {
    if (!mounted) return;
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => JoinGroupPage(
        groupId: invite.groupId,
        inviteId: invite.inviteId,
        onJoined: _selectGroup,
      ),
    ));
  }

  /// Shows the onboarding flow, replacing anything currently above HomePage.
  /// Runs in join mode when an invite is pending.
  ///
  /// Never restarts a flow that is already running: a user part-way through
  /// signing up must not lose what they entered because something (an invite
  /// link, a re-check of the session) asked for onboarding again.
  void _openOnboarding() {
    if (!mounted || _onboardingVisible) return;
    _onboardingJoinMode.value = _pendingInvite != null;
    _onboardingVisible = true;
    final nav = Navigator.of(context);
    nav.popUntil((r) => r.isFirst);
    nav
        .push(MaterialPageRoute(
          builder: (_) => WelcomePage(
            onFinished: () {
              _onboardingVisible = false;
              _testUserLoggedIn();
            },
            joinMode: _onboardingJoinMode,
          ),
        ))
        .then((_) => _onboardingVisible = false);
  }

  /// Make a group the active one (from the overview or after joining a link).
  void _selectGroup(String groupId) {
    if (_selectedGroup == groupId) return;
    setState(() {
      _selectedGroup = groupId;
      _cachedGroupId = groupId;
    });
    _subscribeToGroupDoc(groupId);
  }

  // ---------------------------------------------------------------------------
  // Home screen shortcuts
  // ---------------------------------------------------------------------------

  /// Most launchers only show a handful of home-screen shortcuts (commonly 4),
  /// so once every group's features are combined we cap the list and let the
  /// most-recently-used groups keep their slot.
  static const int _maxShortcuts = 4;

  /// Handles a tap on a home screen shortcut, identified by a
  /// `group:<groupId>:<featureKey>` type string.
  void _handleQuickAction(String type) {
    if (!type.startsWith('group:')) return;
    final rest = type.substring('group:'.length);
    final sep = rest.lastIndexOf(':');
    if (sep == -1) return;
    final groupId = rest.substring(0, sep);
    final featureKey = rest.substring(sep + 1);
    if (groupId.isEmpty || featureKey.isEmpty) return;

    if (_selectedGroup == groupId && _groupDocReady) {
      _jumpToFeature(featureKey);
    } else {
      _pendingShortcutFeature = featureKey;
      _selectGroup(groupId);
    }
  }

  /// Switches the visible tab to [featureKey], if the current group has it
  /// enabled. No-op otherwise, so a voice command naming a disabled feature
  /// leaves the user where they were rather than on a blank tab.
  void _jumpToFeature(String featureKey) {
    final i = _enabledFeatures.indexOf(featureKey);
    if (i != -1 && mounted) setState(() => _selectedIndex = i);
  }

  // ---------------------------------------------------------------------------
  // Siri / Shortcuts
  // ---------------------------------------------------------------------------

  /// Acts on a payload pushed by one of the Swift AppIntents (see
  /// `ios/Runner/AppDelegate.swift` and [SiriService] for the encoding).
  ///
  /// Every branch needs a loaded group, so anything arriving before one is
  /// ready is parked in [_pendingSiriPayload] and replayed by the group-document
  /// listener. That is the normal path, not the edge case: an intent generally
  /// *is* the cold start.
  Future<void> _handleSiriPayload(String payload) async {
    if (!mounted) return;
    if (_selectedGroup == null || !_groupDocReady) {
      _pendingSiriPayload = payload;
      return;
    }

    if (payload.startsWith(kShoppingPayloadPrefix)) {
      await _addShoppingItemFromSiri(
          payload.substring(kShoppingPayloadPrefix.length));
      return;
    }
    if (payload.startsWith(kPlanPayloadPrefix)) {
      await _openPlannedRecipe(payload.substring(kPlanPayloadPrefix.length));
      return;
    }
    if (payload == kOpenRecipesPayload) {
      _jumpToFeature('recipes');
      return;
    }
    if (payload == kOpenShoppingPayload) {
      _jumpToFeature('shopping_list');
    }
  }

  /// Writes a spoken item onto the active group's shopping list, then shows the
  /// list so the user can see it landed. The intent already brought the app to
  /// the foreground, so a snackbar is the confirmation — Siri itself only
  /// acknowledges that the action ran.
  Future<void> _addShoppingItemFromSiri(String text) async {
    final groupId = _selectedGroup;
    if (groupId == null) return;
    if (!_enabledFeatures.contains('shopping_list')) return;

    final result = await addShoppingItemByName(
      text,
      groupId: groupId,
      lang: LanguageService.instance.code.value,
    );
    if (!mounted) return;

    _jumpToFeature('shopping_list');

    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;
    messenger.showSnackBar(SnackBar(
      content: Text(switch (result.outcome) {
        AddItemOutcome.added => l10n.shoppingAdded(result.displayName),
        AddItemOutcome.combined => l10n.shoppingAddedAnother(result.displayName),
        AddItemOutcome.failed => l10n.shoppingAddFailed(text),
      }),
    ));
  }

  /// Opens the recipe behind a `cooking_plan` document — the entity Siri
  /// resolved from a phrase like "open the lasagne". The plan may have been
  /// moved or deleted between the entity store being published and the phrase
  /// being spoken, in which case this falls back to the recipes tab.
  Future<void> _openPlannedRecipe(String planId) async {
    final groupId = _selectedGroup;
    if (groupId == null || planId.isEmpty) return;

    String? recipeId;
    try {
      final plan = await db
          .collection('groups')
          .doc(groupId)
          .collection('cooking_plan')
          .doc(planId)
          .get();
      final id = plan.data()?['recipe'];
      if (id is String && id.isNotEmpty) recipeId = id;
    } catch (_) {}

    if (!mounted) return;
    if (recipeId == null) {
      _jumpToFeature('recipes');
      return;
    }
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => RecipeDetailPage(
        groupId: groupId,
        recipeId: recipeId!,
        access: _aiAccess,
      ),
    ));
  }

  /// Parses the {name, enabledFeatures} shortcut-relevant fields out of a
  /// group document, mirroring the parsing in [_subscribeToGroupDoc].
  ({String name, List<String> enabledFeatures}) _groupInfoFromDoc(Map<String, dynamic> data) {
    final raw = data['enabledFeatures'];
    final parsed = raw is List ? raw.map((e) => e.toString()).where(_allFeatures.contains).toList() : List<String>.of(_defaultEnabledFeatures);
    return (
      name: (data['name'] ?? 'Group').toString(),
      enabledFeatures: parsed.isNotEmpty ? parsed : List<String>.of(_defaultEnabledFeatures),
    );
  }

  /// Rebuilds the home screen shortcuts from every group the user belongs to,
  /// most-recently-used first, capped at [_maxShortcuts].
  Future<void> _refreshShortcuts() async {
    final groups = acceptedGroups;
    if (groups == null) return;

    final sorted = List<QueryDocumentSnapshot<Map<String, dynamic>>>.from(groups)
      ..sort((a, b) {
        final at = a.data()['lastUsed'] as Timestamp?;
        final bt = b.data()['lastUsed'] as Timestamp?;
        if (at == null && bt == null) return 0;
        if (at == null) return 1;
        if (bt == null) return -1;
        return bt.compareTo(at);
      });

    final missing = sorted.map((d) => d.id).where((id) => !_groupInfoCache.containsKey(id)).toList();
    await Future.wait(missing.map((id) async {
      final doc = db.collection('groups').doc(id);
      // The copy on the device first, so the names show at once; the server
      // only when the group was never loaded on this device.
      DocumentSnapshot<Map<String, dynamic>>? snap;
      try {
        snap = await doc.get(const GetOptions(source: Source.cache));
      } catch (_) {}
      if (snap == null || !snap.exists) snap = await doc.get();
      if (snap.exists) _groupInfoCache[id] = _groupInfoFromDoc(snap.data()!);
    }));
    // The names are also what the quick group switcher shows, which is built
    // with the nav bar: redraw it now rather than whenever something else does.
    if (missing.isNotEmpty && mounted) setState(() {});
    if (!mounted || !(Platform.isAndroid || Platform.isIOS)) return;

    final items = <ShortcutItem>[];
    for (final doc in sorted) {
      if (items.length >= _maxShortcuts) break;
      final info = _groupInfoCache[doc.id];
      if (info == null) continue;
      for (final key in info.enabledFeatures) {
        if (items.length >= _maxShortcuts) break;
        if (!_featureIcons.containsKey(key)) continue;
        items.add(ShortcutItem(
          type: 'group:${doc.id}:$key',
          localizedTitle: '${featureLabel(key)} · ${info.name}',
        ));
      }
    }

    final signature = items.map((item) => '${item.type}|${item.localizedTitle}').toList();
    if (listEquals(signature, _lastShortcutSignature)) return;
    _lastShortcutSignature = signature;

    await _quickActions.setShortcutItems(items);
  }

  Future<void> _createGroup() async {
    final newId = await Navigator.of(context).push<String>(
      MaterialPageRoute(builder: (_) => const CreateGroupPage()),
    );
    if (newId != null && mounted) _selectGroup(newId);
  }

  void _openSettings() {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => SettingsPage(access: _aiAccess)));
  }

  void _openProfile() {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ProfilePage()));
  }

  Future<void> _openOverview() async {
    final ids = acceptedGroups?.map((d) => d.id).toList() ?? <String>[];
    if (_selectedGroup != null && _selectedGroup!.isNotEmpty && !ids.contains(_selectedGroup)) {
      ids.insert(0, _selectedGroup!);
    }
    var switched = false;
    await Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => GroupOverviewPage(
        groupIds: ids,
        selectedGroup: _selectedGroup,
        onSelect: (id) {
          if (id != _selectedGroup) switched = true;
          _selectGroup(id);
        },
        canEditIngredients: _canEditIngredients,
        canEditPublicRecipes: _canEditPublicRecipes,
        viewAIUsage: _viewAIUsage,
        aiAccess: _aiAccess,
      ),
    ));
    // Back on the home screen after switching the slow way: the sixth time
    // within a month, explain the quick switch once.
    if (switched && await GroupSwitchEducation.recordSwitchAndShouldExplain() && mounted) {
      showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          icon: const Icon(Icons.swap_vert),
          title: Text(l10n.groupSwitchTitle),
          content: Text(l10n.groupSwitchBody),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: Text(l10n.commonGotIt)),
          ],
        ),
      );
    }
  }

  /// Subscribe to the last-used group's document straight away so its cached
  /// pages render while auth and invite membership are verified in parallel.
  Future<void> _restoreCachedGroup() async {
    final prefs = await SharedPreferences.getInstance();
    final uid = auth.currentUser?.uid;

    // The cache is tagged with the uid that wrote it. After a logout + login
    // into a different account the stale group would otherwise survive (and,
    // for an account with no groups at all, be kept forever by the fallback in
    // the membership listener). Drop it when it belongs to someone else.
    final cachedUid = prefs.getString('selected_group_uid');
    if (uid == null || (cachedUid != null && cachedUid != uid)) {
      await prefs.remove('selected_group');
      await prefs.remove('selected_group_uid');
      _cachedGroupId = null;
      return;
    }

    final cached = prefs.getString('selected_group');
    _cachedGroupId = (cached != null && cached.isNotEmpty) ? cached : null;
    if (cached != null && cached.isNotEmpty && _selectedGroup == null) {
      setState(() => _selectedGroup = cached);
      _subscribeToGroupDoc(cached);
    }
  }

  /// Wipe every trace of the previous account's group so the next sign-in
  /// starts from a clean slate rather than rendering the old group's pages.
  Future<void> _clearGroupState() async {
    _groupListener?.cancel();
    _groupListener = null;
    _groupsStream = null;
    _groupDocListener?.cancel();
    _groupDocListener = null;
    _groupInfoCache.clear();
    _pendingShortcutFeature = null;
    _pendingSiriPayload = null;
    // Drop the previous account's meals from the OS entity store, so an intent
    // can't read them back after sign-out.
    SiriService.instance.clear();
    acceptedGroups = null;
    _selectedGroup = null;
    _cachedGroupId = null;
    _groupDocReady = false;
    _groupDefaultPage = null;
    _tabChosen = false;
    _mealPlannerUnlocked = false;
    _enabledFeatures = List.of(_defaultEnabledFeatures);
    _selectedIndex = 0;
    _notifPrimingChecked = false;
    if (mounted) setState(() {});

    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('selected_group');
    await prefs.remove('selected_group_uid');
  }

  @override
  void dispose() {
    _buildTabsTimer?.cancel();
    _groupListener?.cancel();
    _groupDocListener?.cancel();
    _linkSub?.cancel();
    _shareSub?.cancel();
    _authStateSub?.cancel();
    _fcmTokenSub?.cancel();
    SiriService.instance.dispose();
    LanguageService.instance.code.removeListener(_persistLanguage);
    _onboardingJoinMode.dispose();
    super.dispose();
  }

  /// Returns the OS version, e.g. "15" (Android) or "17.4.1" (iOS).
  ///
  /// `Platform.operatingSystemVersion` isn't usable for this: on Android OEMs
  /// put arbitrary build fingerprints there (e.g. "BP2A.250605.031.A3...")
  /// instead of the actual Android version. device_info_plus gives the real
  /// version on both platforms.
  Future<String> _majorOsVersion() async {
    final deviceInfo = DeviceInfoPlugin();
    return Platform.isAndroid ? (await deviceInfo.androidInfo).version.release : (await deviceInfo.iosInfo).systemVersion;
  }

  // ---------------------------------------------------------------------------
  // Auth check
  // ---------------------------------------------------------------------------

  Future<void> _testUserLoggedIn() async {
    final currentUser = auth.currentUser;

    DocumentSnapshot<Map<String, dynamic>>? userDoc;
    if (currentUser != null) {
      final userRef = firestore.collection('users').doc(currentUser.uid);
      try {
        userDoc = await userRef.get(const GetOptions(source: Source.cache));
      } catch (_) {
        userDoc = null;
      }
      if (userDoc == null || !userDoc.exists) {
        userDoc = await userRef.get();
      } else {
        _refreshUserDoc(userRef);
      }
    }

    if (currentUser == null || !userDoc!.exists) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _openOnboarding());
    } else {
      _canEditIngredients = (userDoc.data())?['editIngredients'] == true;
      _canEditPublicRecipes = (userDoc.data())?['editPublicRecipes'] == true;
      _viewAIUsage = (userDoc.data())?['viewAIUsage'] == true;
      _userDocData = userDoc.data();

      // Adopt the notification opt-outs stored on the profile (source of truth
      // for the backend). Fire-and-forget: a backfill write must not stall
      // startup, and Firestore replays it if we're offline.
      NotificationFeatureSettings.syncFromUserDoc(userDoc.data()).ignore();

      // If the user just signed up/in after tapping an invite link, open the
      // join screen now that they have an account.
      if (_pendingInvite != null) {
        final invite = _pendingInvite!;
        _pendingInvite = null;
        WidgetsBinding.instance.addPostFrameCallback((_) => _openJoinPage(invite));
      }

      // Adopt a group created during onboarding (cached but not yet mirrored
      // by the membership function below).
      await _restoreCachedGroup();

      if (Platform.isAndroid || Platform.isIOS) {
        final uid = auth.currentUser!.uid;

        // Listen to the user's group memberships (server-maintained mirror at
        // users/{uid}/groups). One doc per group the user belongs to.
        _groupsStream = db.collection('users').doc(uid).collection("groups").snapshots();
        _groupListener?.cancel();
        _groupListener = _groupsStream!.listen((snapshot) {
          acceptedGroups = snapshot.docs;

          final ids = acceptedGroups!.map((d) => d.id).toList();

          // Keep the current group if we're still a member (or it's the freshly
          // cached/onboarded group whose mirror may not have synced yet);
          // otherwise fall back to the first membership, then the cached group.
          String? newGroupId;
          if (_selectedGroup != null && (ids.contains(_selectedGroup) || _selectedGroup == _cachedGroupId)) {
            newGroupId = _selectedGroup;
          } else if (ids.isNotEmpty) {
            newGroupId = ids.first;
          } else {
            newGroupId = _cachedGroupId;
          }

          if (_selectedGroup != newGroupId) {
            _selectedGroup = newGroupId;
            _subscribeToGroupDoc(_selectedGroup);
          }

          setState(() {});
          _refreshShortcuts();

          // On this startup only (guarded to once per session), offer the
          // notification priming screen if the user is already in a group with
          // more than one member.
          _maybeShowNotificationPriming(ids);
        });

        // Update user record
        final packageInfo = await PackageInfo.fromPlatform();
        final fcmToken = await _fetchFcmToken();
        final osVersion = await _majorOsVersion();
        await db.collection('users').doc(uid).update({
          'lastLogin': FieldValue.serverTimestamp(),
          'appVersion': packageInfo.version,
          'os': Platform.operatingSystem,
          'osVersion': osVersion,
          'language': LanguageService.instance.code.value,
          if (fcmToken != null) 'fcmTokens': FieldValue.arrayUnion([fcmToken]),
        }).catchError((
          error,
        ) {
          if (kDebugMode) print("Failed to update user: $error");
        });
      }
    }
  }

  /// Re-fetch the user doc from the server after the cached copy was used, so a
  /// server-side change to the ingredient-edit flag is picked up this session.
  Future<void> _refreshUserDoc(DocumentReference<Map<String, dynamic>> userRef) async {
    try {
      final fresh = await userRef.get(const GetOptions(source: Source.server));
      if (!mounted || !fresh.exists) return;
      // Pick up notification opt-outs changed on another device this session.
      NotificationFeatureSettings.syncFromUserDoc(fresh.data()).ignore();
      final canEdit = fresh.data()?['editIngredients'] == true;
      if (canEdit != _canEditIngredients) {
        setState(() => _canEditIngredients = canEdit);
      }
      final canEditPublic = fresh.data()?['editPublicRecipes'] == true;
      if (canEditPublic != _canEditPublicRecipes) {
        setState(() => _canEditPublicRecipes = canEditPublic);
      }
      final viewAIUsage = fresh.data()?['viewAIUsage'] == true;
      if (viewAIUsage != _viewAIUsage) {
        setState(() => _viewAIUsage = viewAIUsage);
      }
      // Pick up a server-side tier change or updated usage counter this session.
      final freshAccess = AiAccess.fromUserData(fresh.data(), mealPlannerGroupUnlocked: _mealPlannerUnlocked);
      if (freshAccess != _aiAccess) {
        setState(() => _userDocData = fresh.data());
      }
    } catch (_) {}
  }

  /// Record the group as the most recently used one for this user. Updates the
  /// membership mirror only when it exists (never creates a stray doc).
  void _touchGroupLastUsed(String groupId) {
    final uid = auth.currentUser?.uid;
    if (uid == null) return;
    db.collection('users').doc(uid).collection('groups').doc(groupId).update({'lastUsed': FieldValue.serverTimestamp()}).catchError((_) {});
  }

  // ---------------------------------------------------------------------------
  // Group document listener (features + defaultPage)
  // ---------------------------------------------------------------------------

  void _subscribeToGroupDoc(String? groupId) {
    _groupDocListener?.cancel();
    _groupDocListener = null;
    _groupDocReady = false;

    if (groupId == null) {
      // No group left: reset the feature list and tab index so the shell can't
      // keep rendering the previous group's pages.
      _enabledFeatures = List.of(_defaultEnabledFeatures);
      _groupDefaultPage = null;
      _tabChosen = false;
      _mealPlannerUnlocked = false;
      _selectedIndex = 0;
      return;
    }

    _touchGroupLastUsed(groupId);
    final uid = auth.currentUser?.uid;
    SharedPreferences.getInstance().then((p) {
      p.setString('selected_group', groupId);
      // Tag the cache with its owner so another account can't restore it.
      if (uid != null) p.setString('selected_group_uid', uid);
    });

    _groupDocListener = db.collection('groups').doc(groupId).snapshots().listen((snapshot) {
      if (!snapshot.exists) {
        // The selected/cached group no longer exists. If it isn't among our
        // memberships either, drop the selection so the no-group screen shows
        // instead of hanging on the loading spinner.
        final ids = acceptedGroups?.map((d) => d.id).toList() ?? const <String>[];
        if (!ids.contains(groupId)) {
          setState(() {
            _selectedGroup = null;
            _cachedGroupId = null;
            _groupDocReady = false;
          });
          _subscribeToGroupDoc(null);
        }
        return;
      }

      final data = snapshot.data()!;

      // --- enabled features ---------------------------------------------------
      // The group document stores an ordered list like:
      //   enabledFeatures: ["shopping_list", "recipes"]
      // Unknown keys are silently ignored; known keys keep the document's order.
      final raw = data['enabledFeatures'];
      final List<String> parsed = raw is List ? raw.map((e) => e.toString()).where(_allFeatures.contains).toList() : List.of(_defaultEnabledFeatures);

      final enabled = parsed.isNotEmpty ? parsed : List.of(_defaultEnabledFeatures);

      // --- default startup page -----------------------------------------------
      final String? defaultPage = data['defaultPage'] as String?;

      final bool mealPlannerUnlocked = data['mealPlannerUnlocked'] as bool? ?? false;

      // A shortcut tap targeting this group takes priority over the group's
      // own default page, but only for the tap that requested it.
      final String? shortcutFeature = _pendingShortcutFeature;
      _pendingShortcutFeature = null;

      setState(() {
        _groupDocReady = true;
        _enabledFeatures = enabled;
        _groupDefaultPage = defaultPage;
        _mealPlannerUnlocked = mealPlannerUnlocked;

        // Resolve selected index: a pending shortcut, then (only for the first
        // group shown since launch) the group's default page, else the tab
        // you were on if this group has it, else the first tab.
        _selectedIndex = _resolveSelectedIndex(
            preferredFeature: shortcutFeature ?? (_tabChosen ? null : _groupDefaultPage),
            currentFeature: _currentFeatureKey,
            features: _enabledFeatures);
        _tabChosen = true;
      });

      _groupInfoCache[groupId] = _groupInfoFromDoc(data);
      _refreshShortcuts();

      // Publish this group's upcoming meals as Siri entities, so "what are we
      // cooking?" can be answered without launching the app.
      SiriService.instance.syncPlannedRecipes(groupId);

      // Replay an intent that fired before the group was ready — the usual
      // case, since a Siri phrase is typically what launched the app.
      if (_pendingSiriPayload != null) {
        final payload = _pendingSiriPayload!;
        _pendingSiriPayload = null;
        _handleSiriPayload(payload);
      }

      // Replay a recipe link that was shared before the group was ready.
      if (_aiAccess.canGenerateRecipes && _pendingSharedUrl != null) {
        final url = _pendingSharedUrl!;
        _pendingSharedUrl = null;
        _openRecipeFromUrl(url);
      }
      // Replay recipe images that were shared before the group was ready.
      if (_aiAccess.canGenerateRecipes && _pendingSharedImages != null) {
        final pending = _pendingSharedImages!;
        _pendingSharedImages = null;
        _openRecipeFromImagePayloads(pending);
      }
      // Replay a shared recipe link tapped before a group was ready.
      if (_pendingSharedRecipe != null) {
        final pending = _pendingSharedRecipe!;
        _pendingSharedRecipe = null;
        _openSharedRecipe(pending.groupId, pending.recipeId);
      }
      // Replay a public-recipe link tapped before a group was ready.
      if (_pendingPublicRecipe != null) {
        final pending = _pendingPublicRecipe!;
        _pendingPublicRecipe = null;
        _openPublicRecipe(pending);
      }
    }, onError: (Object e) {
      debugPrint('Group doc listener error: $e');
      // A permission denial means we're not a member of this group (e.g. a
      // group cached by a previously signed-in account). Drop it so the
      // no-group screen shows instead of the previous account's pages.
      final denied = e is FirebaseException && e.code == 'permission-denied';
      if (!denied || !mounted) return;
      final ids = acceptedGroups?.map((d) => d.id).toList() ?? const <String>[];
      if (ids.contains(groupId)) return;
      setState(() {
        _selectedGroup = null;
        _cachedGroupId = null;
        _groupDocReady = false;
      });
      _subscribeToGroupDoc(null);
    });
  }

  /// Returns the feature key that is currently visible, or null.
  String? get _currentFeatureKey {
    if (_selectedIndex < _enabledFeatures.length) {
      return _enabledFeatures[_selectedIndex];
    }
    return null;
  }

  static int _resolveSelectedIndex({required String? preferredFeature, required String? currentFeature, required List<String> features}) {
    if (features.isEmpty) return 0;

    // 1. Group-defined default page
    if (preferredFeature != null) {
      final i = features.indexOf(preferredFeature);
      if (i != -1) return i;
    }

    // 2. Keep current tab if still available
    if (currentFeature != null) {
      final i = features.indexOf(currentFeature);
      if (i != -1) return i;
    }

    // 3. First available
    return 0;
  }

  // ---------------------------------------------------------------------------
  // Widget helpers
  // ---------------------------------------------------------------------------

  /// On iPhones with a home indicator, [NavigationBar]'s internal [SafeArea]
  /// adds the full ~34pt bottom inset below the bar, which looks like a large
  /// empty gap. Halve that inset on iOS so the bar sits closer to the edge
  /// while still clearing the gesture area.
  ///
  /// The [Builder] matters: [Scaffold] hands its `bottomNavigationBar` a
  /// MediaQuery with `padding.top` already zeroed. Reading MediaQuery from the
  /// enclosing State's context instead would pull in the full status-bar inset
  /// and NavigationBar's SafeArea would then pad the *top* of the bar with it.
  Widget _withTrimmedBottomInset(Widget bar) {
    if (!Platform.isIOS) return bar;
    return Builder(
      builder: (BuildContext context) {
        final MediaQueryData mq = MediaQuery.of(context);
        // Use padding (not viewPadding) so the inset still collapses to 0 when
        // the keyboard is up, exactly as an untouched NavigationBar would.
        final double inset = mq.padding.bottom;
        if (inset <= 0) return bar; // home-button iPhones, nothing to trim
        // Half the inset, then 4dp closer to the edge still.
        final double trimmed = clampDouble(inset * 0.5 - 4, 0, inset);
        return MediaQuery(
          data: mq.copyWith(
            padding: mq.padding.copyWith(bottom: trimmed),
          ),
          child: bar,
        );
      },
    );
  }

  void _onDestinationSelected(int index) {
    if (index < _enabledFeatures.length) {
      setState(() => _selectedIndex = index);
    } else {
      _openOverview(); // trailing "More" entry → groups + settings
    }
  }

  List<NavigationDestination> _buildDestinations() {
    final dests = _enabledFeatures.map((key) {
      return NavigationDestination(icon: Icon(_featureIcons[key]!), label: featureLabel(key));
    }).toList();
    // Trailing entry for group switching + app settings (replaces the app bar).
    // Holding it opens a quick group switcher instead.
    dests.add(NavigationDestination(
      icon: GroupQuickSwitch(
        groups: _groupsByLastUsed(),
        selectedGroup: _selectedGroup,
        onSelect: (id) {
          _selectGroup(id);
          // Found it on their own: no need to explain it any more.
          GroupSwitchEducation.markDone();
        },
        child: const Icon(Icons.menu),
      ),
      label: l10n.navMore,
    ));
    return dests;
  }

  /// (id, name) of every group the user is in: the current one first, then by
  /// when each was last used.
  List<(String, String)> _groupsByLastUsed() {
    final docs = List.of(acceptedGroups ?? const <QueryDocumentSnapshot<Map<String, dynamic>>>[])
      ..sort((a, b) {
        if (a.id == _selectedGroup) return -1;
        if (b.id == _selectedGroup) return 1;
        final at = a.data()['lastUsed'] as Timestamp?;
        final bt = b.data()['lastUsed'] as Timestamp?;
        if (at == null && bt == null) return 0;
        if (at == null || bt == null) return at == null ? 1 : -1;
        return bt.compareTo(at);
      });
    return [for (final d in docs) (d.id, _groupInfoCache[d.id]?.name ?? l10n.groupFallbackName)];
  }

  Widget _buildPage(String featureKey, {required bool shoppingListEnabled}) {
    switch (featureKey) {
      case 'shopping_list':
        return ShoppingListPage(groupId: _selectedGroup!);
      case 'recipes':
        return RecipePage(groupId: _selectedGroup!, shoppingListEnabled: shoppingListEnabled, access: _aiAccess, canEditPublicRecipes: _canEditPublicRecipes, controller: _recipePageController);
      case 'todos':
        // Replace with your real TodosPage when ready
        return _PlaceholderPage(label: featureLabel('todos'));
      case 'money':
        return MoneyPage(groupId: _selectedGroup!);
      default:
        return const SizedBox.shrink();
    }
  }

  // ---------------------------------------------------------------------------
  // Build
  // ---------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final bool groupReady = _selectedGroup != null && _selectedGroup!.isNotEmpty && _groupDocReady;
    final bool noGroups = acceptedGroups != null && acceptedGroups!.isEmpty && (_selectedGroup == null || _selectedGroup!.isEmpty);
    final bool shoppingListEnabled = _enabledFeatures.contains('shopping_list');
    final size = MediaQuery.sizeOf(context);
    final bool useRail = size.width > size.height;
    if (groupReady) {
      final current = _currentFeatureKey;
      if (current != null) _builtTabs.add(current);
      // The rest follow a few seconds after the first tab is on screen.
      if (_buildTabsTimer == null && _enabledFeatures.any((k) => !_builtTabs.contains(k))) {
        _buildTabsTimer = Timer(const Duration(seconds: 3), _buildNextTab);
      }
    }

    return AnimatedBuilder(
      animation: Listenable.merge(
          [_recipePageController.hasSearch, _recipePageController.keyboardVisible]),
      builder: (context, child) {
        final hasSearch = _recipePageController.hasSearch.value;
        final keyboardVisible = _recipePageController.keyboardVisible.value;
        final onRecipes = _currentFeatureKey == 'recipes';
        return PopScope(
          // On the recipes tab, back first dismisses the keyboard if it's
          // open; only once it's closed does back clear an active search,
          // before finally falling through to the normal back/exit behaviour.
          canPop: !(onRecipes && (keyboardVisible || hasSearch)),
          onPopInvokedWithResult: (didPop, _) {
            if (didPop) return;
            if (keyboardVisible) {
              FocusManager.instance.primaryFocus?.unfocus();
              return;
            }
            _recipePageController.clearSearchIfActive();
          },
          child: child!,
        );
      },
      child: Scaffold(
      bottomNavigationBar: groupReady && !useRail
          ? _withTrimmedBottomInset(
              NavigationBar(
                height: 60,
                destinations: _buildDestinations(),
                labelBehavior: NavigationDestinationLabelBehavior.alwaysHide,
                selectedIndex: _selectedIndex,
                onDestinationSelected: _onDestinationSelected,
              ),
            )
          : null,
      body: SafeArea(
        child: Row(
        children: [
        // In landscape the bar moves to the side, where it costs width rather
        // than the scarce height.
        if (groupReady && useRail)
          NavigationRail(
            labelType: NavigationRailLabelType.none,
            groupAlignment: 0,
            destinations: [
              for (final d in _buildDestinations())
                NavigationRailDestination(icon: d.icon, label: Text(d.label)),
            ],
            selectedIndex: _selectedIndex,
            onDestinationSelected: _onDestinationSelected,
          ),
        Expanded(
        child: groupReady
          ? IndexedStack(
              index: _selectedIndex,
              children: [
                for (final (i, key) in _enabledFeatures.indexed)
                  if (i == _selectedIndex || _builtTabs.contains(key))
                    // Keyed by group, so another group always gets new pages.
                    // The pages read their group once, in initState. Without
                    // the key, a switch whose group document came from the
                    // cache before the next frame kept the old pages: they
                    // showed the old group, and the recipes page even wrote
                    // new plans into it.
                    KeyedSubtree(
                      key: ValueKey('$_selectedGroup/$key'),
                      child: _buildPage(key, shoppingListEnabled: shoppingListEnabled),
                    )
                  else
                    const SizedBox.shrink(),
              ],
            )
          : noGroups
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(48.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.group_off, size: 32),
                    const SizedBox(height: 16),
                    Text(
                      l10n.homeNoGroup,
                      style: TextStyle(fontSize: 18),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 32),
                    SizedBox(
                      width: 260,
                      height: 72,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(20),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            animatedBackground(),
                            Material(
                              color: Colors.transparent,
                              child: InkWell(
                                onTap: _createGroup,
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(Icons.add, color: Colors.white, size: 28),
                                    SizedBox(width: 8),
                                    Text(
                                      l10n.groupsNew,
                                      style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w600),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: _openProfile,
                      child: Text(l10n.homeProfileSettings),
                    ),
                    TextButton(
                      onPressed: _openSettings,
                      child: Text(l10n.groupsAppSettings),
                    ),
                  ],
                ),
              ),
            )
          : const Center(child: CupertinoActivityIndicator()),
        ),
        ],
        ),
      ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Placeholder page for features not yet implemented
// ---------------------------------------------------------------------------

class _PlaceholderPage extends StatelessWidget {
  const _PlaceholderPage({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.construction, size: 40),
          const SizedBox(height: 12),
          Text(l10n.homeComingSoon(label), style: Theme.of(context).textTheme.titleMedium),
        ],
      ),
    );
  }
}
