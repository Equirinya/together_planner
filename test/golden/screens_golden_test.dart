// Screenshots of the main screens at phone, tablet and landscape sizes, drawn
// from fake data so they need no device and no real Firebase project.
//
// Skipped in a normal `flutter test` run (see dart_test.yaml). To redraw them:
//   flutter test test/golden --tags golden --run-skipped --update-goldens
// The images land in test/golden/goldens/.
@Tags(['golden'])
library;

import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_core_platform_interface/test.dart';
import 'package:flutter/foundation.dart' show debugDefaultTargetPlatformOverride;
import 'package:flutter/gestures.dart' show kLongPressTimeout;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:couple_planner/core/firebase.dart';
import 'package:couple_planner/core/language.dart';
import 'package:couple_planner/core/version_gate.dart';
import 'package:couple_planner/features/ingredients/models/ingredients.dart';
import 'package:couple_planner/features/ingredients/services/units_cache.dart';
import 'package:couple_planner/features/ai/ai_access.dart';
import 'package:couple_planner/features/money/pages/money_page.dart';
import 'package:couple_planner/features/groups/widgets/group_quick_switch.dart';
import 'package:couple_planner/features/recipes/pages/meal_plan_flow.dart';
import 'package:couple_planner/features/recipes/pages/recipe_detail.dart';
import 'package:couple_planner/features/recipes/pages/recipe_page.dart';
import 'package:couple_planner/features/recipes/pages/swipe_to_plan_flow.dart';
import 'package:couple_planner/features/recipes/services/meal_plan_service.dart';
import 'package:couple_planner/features/recipes/services/swipe_session_service.dart';
import 'package:couple_planner/features/settings/pages/settings_page.dart';
import 'package:couple_planner/features/shopping_list/pages/shopping_list_page.dart';
import 'package:couple_planner/main.dart' show buildAppTheme;

const groupId = 'g1';
const myUid = 'me';
const access = AiAccess(tier: AiAccess.tierHigher, mealPlannerGroupUnlocked: true);
final today = DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day);

const recipes = [
  ('pasta', 'Creamy tomato pasta', ['Vegetarian'], 25),
  ('curry', 'Chickpea coconut curry', ['Vegan', 'Gluten-free'], 35),
  ('salad', 'Greek salad with feta', ['Vegetarian'], 15),
  ('soup', 'Roasted pumpkin soup', ['Vegan'], 45),
  ('tacos', 'Fish tacos with lime slaw', <String>[], 30),
  ('risotto', 'Mushroom risotto', ['Vegetarian', 'Gluten-free'], 40),
  ('pancakes', 'Fluffy oat pancakes', ['Vegetarian'], 20),
];

const sizes = <String, Size>{
  'phone': Size(412, 915),
  'phone_landscape': Size(915, 412),
  'tablet': Size(800, 1280),
  'tablet_landscape': Size(1280, 800),
};

/// Real fonts instead of the test font's black boxes: Roboto and the Material
/// icons from the Flutter SDK, Material Design Icons from its package.
Future<void> loadFonts() async {
  final flutterRoot = Platform.environment['FLUTTER_ROOT']!;
  final sdkFonts = '$flutterRoot/bin/cache/artifacts/material_fonts';
  Future<void> load(String family, List<String> files) async {
    final loader = FontLoader(family);
    for (final f in files) {
      loader.addFont(Future.value(ByteData.sublistView(File(f).readAsBytesSync())));
    }
    await loader.load();
  }

  await load('Roboto', [
    for (final w in ['Regular', 'Medium', 'Bold', 'Light']) '$sdkFonts/Roboto-$w.ttf',
  ]);
  await load('MaterialIcons', ['$sdkFonts/MaterialIcons-Regular.otf']);
  final pubCache = Platform.environment['PUB_CACHE'] ?? '${Platform.environment['HOME']}/.pub-cache';
  final mdi = Directory('$pubCache/hosted/pub.dev')
      .listSync()
      .firstWhere((d) => d.path.contains('flutter_material_design_icons-'));
  await load('packages/flutter_material_design_icons/Material Design Icons',
      ['${mdi.path}/assets/materialdesignicons-webfont.ttf']);
}

Future<void> seed(FakeFirebaseFirestore db) async {
  final group = db.collection('groups').doc(groupId);
  await group.set({
    'name': 'Home',
    'enabledFeatures': ['shopping_list', 'recipes', 'money'],
    'currency': 'EUR',
  });
  for (final uid in [myUid, 'judith']) {
    await group.collection('members').doc(uid).set({'role': 'admin', 'status': 'active'});
  }
  await db.collection('users_public').doc('judith').set({'username': 'Judith'});
  await db.collection('users_public').doc(myUid).set({'username': 'Jacob'});
  await db.collection('users').doc(myUid).set({'username': 'Jacob', 'language': 'en'});

  final now = DateTime(2026, 12, 2, 10);
  final items = [
    ('Bananas', 'fruits_and_vegetables', {'pcs': 6}),
    ('Cherry tomatoes', 'fruits_and_vegetables', {'g': 250}),
    ('Red onions', 'fruits_and_vegetables', null),
    ('Sourdough bread', 'bread_and_bakery', null),
    ('Oat milk', 'dairy_and_eggs', {'l': 2}),
    ('Eggs', 'dairy_and_eggs', {'pcs': 10}),
    ('Greek yoghurt', 'dairy_and_eggs', {'g': 500}),
    ('Spaghetti', 'grains_and_pasta', {'g': 500}),
    ('Chickpeas', 'canned_and_packaged_goods', {'pcs': 2}),
    ('Dark chocolate', 'snacks_and_sweets', null),
    ('Sparkling water', 'beverages', {'pcs': 6}),
    ('Toothpaste', 'hygiene', null),
  ];
  for (var i = 0; i < recipes.length; i++) {
    final (id, name, dietary, time) = recipes[i];
    final recipe = group.collection('recipes').doc(id);
    await recipe.set({
      'name': name,
      'description': 'A quick weeknight favourite that comes together in one pan.',
      'creator': myUid,
      'createdAt': Timestamp.fromDate(now.subtract(Duration(days: i))),
      'lastUsedAt': Timestamp.fromDate(now.subtract(Duration(days: i * 2))),
      'time': time,
      'servings': 2,
      'tags': ['quick', 'dinner'],
      'dietary': dietary,
      'images': <String>[],
      'steps': [
        'Bring a large pot of salted water to the boil and cook the pasta until al dente.',
        'Meanwhile soften the onion and garlic in olive oil over medium heat for 5 minutes.',
        'Add the tomatoes and simmer until thick, then stir in the cream and season.',
        'Toss the pasta with the sauce and a splash of cooking water, top with basil.',
      ],
    });
    for (final (n, q) in [('Spaghetti', {'g': 200}), ('Onion', {'pcs': 1}), ('Garlic', {'pcs': 2}), ('Tomatoes', {'g': 400}), ('Cream', {'ml': 100})]) {
      await recipe.collection('ingredients').add({
        'ingredientId': '1',
        'displayName': n,
        'description': '',
        'quantity': q,
        'category': 'fruits_and_vegetables',
      });
    }
    if (i < 3) {
      await group.collection('cooking_plan').add({
        'recipe': id,
        'servings': 2,
        'plannedFor': Timestamp.fromDate(today.add(Duration(days: i))),
        'itemIds': <String>[],
        'quantities': <Map<String, num>>[],
      });
    }
  }

  final money = [
    ('Groceries Rewe', {myUid: 6345}, {myUid: 3173, 'judith': 3172}, 'groceries', 0),
    ('Dinner at Luigi\'s', {'judith': 8200}, {myUid: 4100, 'judith': 4100}, 'eatingOut', 1),
    ('Train tickets', {myUid: 5980}, {myUid: 2990, 'judith': 2990}, 'transport', 3),
    ('Electricity', {'judith': 9400}, {myUid: 4700, 'judith': 4700}, 'utilities', 6),
  ];
  for (final (description, paidBy, owes, category, daysAgo) in money) {
    final amount = paidBy.values.reduce((a, b) => a + b);
    await group.collection('money_entries').add({
      'type': 'expense',
      'description': description,
      'amount': amount,
      'currency': 'EUR',
      'date': Timestamp.fromDate(today.subtract(Duration(days: daysAgo))),
      'paidBy': paidBy,
      'splitMode': 'equal',
      'splitInput': {for (final k in owes.keys) k: 1},
      'owes': owes,
      'category': category,
      'createdAt': Timestamp.fromDate(now.subtract(Duration(days: daysAgo))),
      'createdBy': myUid,
    });
  }

  // A payment, so the money list shows one in its own (blue) colour.
  await group.collection('money_entries').add({
    'type': 'settlement',
    'description': '',
    'amount': 2000,
    'currency': 'EUR',
    'date': Timestamp.fromDate(today.subtract(const Duration(days: 2))),
    'paidBy': {myUid: 2000},
    'splitMode': 'settlement',
    'splitInput': {'judith': 2000},
    'owes': {'judith': 2000},
    'createdAt': Timestamp.fromDate(now.subtract(const Duration(days: 2))),
    'createdBy': myUid,
  });

  final session = group.collection('swipe_sessions').doc('s1');
  await session.set({
    'createdBy': myUid,
    'status': 'ready',
    'dates': [for (var d = 0; d < 4; d++) swipeDateKey(today.add(Duration(days: d)))],
    'people': 2,
    'participants': [myUid, 'judith'],
    'finished': [myUid, 'judith'],
    'deck': [
      for (final (id, name, dietary, time) in recipes)
        {'cardId': 'own:$id', 'source': 'own', 'recipeId': id, 'name': name, 'dietary': dietary, 'time': time},
    ],
  });
  await session.collection('votes').doc(myUid).set({
    'loves': ['own:curry'],
    'likes': ['own:pasta', 'own:soup', 'own:risotto', 'own:pancakes'],
    'dislikes': ['own:tacos', 'own:salad'],
    'seen': [for (final r in recipes) 'own:${r.$1}'],
    'finishedAt': Timestamp.fromDate(now),
  });
  await session.collection('votes').doc('judith').set({
    'loves': ['own:pasta'],
    'likes': ['own:curry', 'own:salad', 'own:pancakes'],
    'dislikes': ['own:soup', 'own:tacos'],
    'seen': [for (final r in recipes) 'own:${r.$1}'],
    'finishedAt': Timestamp.fromDate(now),
  });

  for (var i = 0; i < items.length; i++) {
    final (name, category, quantity) = items[i];
    await group.collection('shopping_list').add({
      'ingredientId': '1',
      'displayName': name,
      'description': '',
      'createdAt': Timestamp.fromDate(now.add(Duration(minutes: i))),
      'quantity': quantity,
      'doneAt': null,
      'category': category,
    });
  }
}

/// The app's navigation around [page]: the same bottom bar as HomePage, or its
/// side rail in landscape. HomePage itself can't run in a test, because it only
/// loads groups on Android and iOS.
/// The group the quick switcher on "More" last switched to.
String? switchedToGroup;

/// The "More" icon as the app draws it: holding it opens the group switcher.
Widget moreIcon() => GroupQuickSwitch(
      groups: const [('g1', 'Jacob & Judith'), ('g2', 'WG Kastanienallee'), ('g3', 'Family')],
      selectedGroup: 'g1',
      onSelect: (id) => switchedToGroup = id,
      child: const Icon(Icons.menu),
    );

Widget shell(Widget page, int selectedIndex) => MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(const Color(0xFF2E7D5B), Brightness.light),
      home: Builder(builder: (context) {
        const icons = [Icons.shopping_bag, Icons.restaurant, Icons.account_balance_wallet];
        final size = MediaQuery.sizeOf(context);
        final useRail = size.width > size.height;
        return Scaffold(
          bottomNavigationBar: useRail
              ? null
              : NavigationBar(
                  height: 60,
                  labelBehavior: NavigationDestinationLabelBehavior.alwaysHide,
                  selectedIndex: selectedIndex,
                  destinations: [
                    for (final i in icons) NavigationDestination(icon: Icon(i), label: ''),
                    NavigationDestination(icon: moreIcon(), label: ''),
                  ],
                ),
          body: SafeArea(
            child: Row(
              children: [
                if (useRail)
                  NavigationRail(
                    labelType: NavigationRailLabelType.none,
                    groupAlignment: 0,
                    selectedIndex: selectedIndex,
                    destinations: [
                      for (final i in icons) NavigationRailDestination(icon: Icon(i), label: const Text('')),
                      NavigationRailDestination(icon: moreIcon(), label: const Text('')),
                    ],
                  ),
                Expanded(child: page),
              ],
            ),
          ),
        );
      }),
    );

/// The stock core mock, plus a storage bucket: without one Storage throws
/// before an image load even starts, instead of failing like a missing image.
class _FirebaseCore implements TestFirebaseCoreHostApi {
  final options = CoreFirebaseOptions(
    apiKey: 'test',
    projectId: 'test',
    appId: 'test',
    messagingSenderId: 'test',
    storageBucket: 'test.appspot.com',
  );

  @override
  Future<CoreInitializeResponse> initializeApp(String appName, CoreFirebaseOptions request) async =>
      CoreInitializeResponse(name: appName, options: options, pluginConstants: {});

  @override
  Future<List<CoreInitializeResponse>> initializeCore() async =>
      [CoreInitializeResponse(name: defaultFirebaseAppName, options: options, pluginConstants: {})];

  @override
  Future<CoreFirebaseOptions> optionsFromResource() async => options;
}

/// The logo is decoded outside the fake clock; give it real time to arrive.
/// Also draws real shadows for the store button (tests outline them otherwise).
Future<void> logoLoaded(WidgetTester tester) async {
  debugDisableShadows = false;
  await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 300)));
}

Widget app(Widget page) => MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(const Color(0xFF2E7D5B), Brightness.light),
      home: page,
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  TestFirebaseCoreHostApi.setUp(_FirebaseCore());
  // Cached images live on disk in the app; here there is no image to cache.
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
    const MethodChannel('plugins.flutter.io/path_provider'),
    (call) async => Directory.systemTemp.path,
  );

  setUpAll(() async {
    await Firebase.initializeApp();
    await loadFonts();
  });

  late FakeFirebaseFirestore db;
  setUp(() async {
    // No keyboard in a test, so its visibility stream never reports anything.
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockStreamHandler(
      const EventChannel('flutter_keyboard_visibility'),
      MockStreamHandler.inline(onListen: (_, __) {}),
    );
    SharedPreferences.setMockInitialValues({});
    db = FakeFirebaseFirestore();
    await seed(db);
    firestore = db;
    auth = MockFirebaseAuth(signedIn: true, mockUser: MockUser(uid: myUid, displayName: 'Jacob'));
  });

  /// Draws [build] at every size. [then] can tap into a sub-screen first.
  Future<void> shoot(WidgetTester tester, String name, Widget Function() build,
      {Future<void> Function()? then}) async {
    addTearDown(tester.view.reset);
    for (final entry in sizes.entries) {
      tester.view.physicalSize = entry.value * 1.5;
      tester.view.devicePixelRatio = 1.5;
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(build());
      for (var i = 0; i < 4; i++) {
        await tester.pump(const Duration(milliseconds: 500));
      }
      if (then != null) {
        await then();
        for (var i = 0; i < 4; i++) {
          await tester.pump(const Duration(milliseconds: 500));
        }
      }
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/${name}_${entry.key}.png'));
    }
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  }

  testWidgets('shopping list', (tester) async {
    await shoot(tester, 'shopping_list', () => shell(const ShoppingListPage(groupId: groupId), 0));
  });

  testWidgets('recipes', (tester) async {
    await shoot(tester, 'recipes',
        () => shell(const RecipePage(groupId: groupId, shoppingListEnabled: true, access: access), 1));
  });

  testWidgets('new recipe sheet', (tester) async {
    await shoot(tester, 'new_recipe_sheet',
        () => shell(const RecipePage(groupId: groupId, shoppingListEnabled: true, access: access), 1),
        then: () async {
          await tester.enterText(find.byType(SearchBar), 'Shakshuka');
          await tester.pump();
          await tester.tap(find.byIcon(Icons.add).last);
        });
  });

  testWidgets('new recipe sheet with a link', (tester) async {
    await shoot(tester, 'new_recipe_sheet_link',
        () => shell(const RecipePage(groupId: groupId, shoppingListEnabled: true, access: access), 1),
        then: () async {
          await tester.tap(find.byIcon(Icons.add).last);
          await tester.pump(const Duration(milliseconds: 500));
          await tester.enterText(find.byType(TextField).last, 'https://example.com/shakshuka make it spicy');
        });
  });

  testWidgets('search offers the text as a new recipe', (tester) async {
    await shoot(tester, 'recipe_search_new_tile',
        () => shell(const RecipePage(groupId: groupId, shoppingListEnabled: true, access: access), 1),
        then: () async {
          await tester.enterText(find.byType(SearchBar), 'shakshuka');
          await tester.pump();
          expect(find.text('Shakshuka'), findsOneWidget);
        });
  });

  testWidgets('a link in the search highlights the add button', (tester) async {
    await shoot(tester, 'recipe_search_link',
        () => shell(const RecipePage(groupId: groupId, shoppingListEnabled: true, access: access), 1),
        then: () async {
          await tester.enterText(find.byType(SearchBar), 'https://example.com/shakshuka');
          await tester.pump();
          expect(find.byIcon(Icons.public), findsWidgets);
        });
  });

  testWidgets('empty recipe offers the AI', (tester) async {
    await firestore.collection('groups').doc(groupId).collection('recipes').doc('empty').set({
      'name': 'Shakshuka', 'description': '', 'creator': myUid, 'createdAt': Timestamp.now(),
      'lastUsedAt': null, 'preparationTime': 0, 'time': 0, 'servings': 2,
      'tags': <String>[], 'images': <String>[], 'steps': <String>[],
    });
    await shoot(tester, 'recipe_empty_ai',
        () => app(const RecipeDetailPage(groupId: groupId, recipeId: 'empty', access: access)));
  });

  testWidgets('recipe detail', (tester) async {
    await shoot(tester, 'recipe_detail',
        () => app(const RecipeDetailPage(groupId: groupId, recipeId: 'pasta', access: access)));
  });

  // A recipe without a serving count counts as 2 servings when planned, so a
  // plan for 4 must show its amounts doubled (it used to show them unscaled).
  testWidgets('recipe opened from a plan shows amounts for the plan', (tester) async {
    final group = firestore.collection('groups').doc(groupId);
    final cake = group.collection('recipes').doc('cake');
    await cake.set({'name': 'Lemon cake', 'servings': null, 'steps': ['Bake.'], 'images': <String>[]});
    await cake.collection('ingredients').add({
      'ingredientId': '1', 'displayName': 'Flour', 'description': '',
      'quantity': {'g': 250}, 'category': 'baking',
    });
    final plan = group.collection('cooking_plan').doc('cake_plan');
    await plan.set({'recipe': 'cake', 'servings': 4, 'plannedFor': Timestamp.now()});

    await tester.pumpWidget(app(RecipeDetailPage(
        groupId: groupId, recipeId: 'cake', access: access, planRef: plan, planServings: 4)));
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 500));
    }
    expect(find.text('4'), findsOneWidget);
    expect(find.textContaining('500'), findsOneWidget);

    // The stepper changes the plan, and the amounts follow it.
    await tester.tap(find.byIcon(Icons.add).first);
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('5'), findsOneWidget);
    expect(find.textContaining('625'), findsOneWidget);
    expect((await plan.get()).get('servings'), 5);
    expect((await cake.get()).get('servings'), isNull);

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  });

  // Hold "More", slide to the next group, let go: it switches to that group.
  testWidgets('group switcher', (tester) async {
    TestGesture? finger;
    await shoot(tester, 'group_switcher', () => shell(const MoneyPage(groupId: groupId), 2), then: () async {
      await finger?.up();
      final more = tester.getCenter(find.byIcon(Icons.menu));
      finger = await tester.startGesture(more);
      await tester.pump(kLongPressTimeout + const Duration(milliseconds: 50));
      // Above a bottom bar the current group is the row nearest the finger;
      // beside a rail the list opens to the right with it on top.
      final list = tester.getRect(find.byType(Material).last);
      final secondRow = tester.view.physicalSize.width > tester.view.physicalSize.height
          ? Offset(list.center.dx, list.top + 8 + 52 * 1.5)
          : Offset(more.dx, list.bottom - 8 - 52 * 1.5);
      await finger!.moveTo(secondRow);
    });

    // Letting go on that row switches; letting go off the list does not.
    tester.view.physicalSize = sizes['phone']! * 1.5;
    tester.view.devicePixelRatio = 1.5;
    Future<void> holdAndRelease(Offset Function(Rect list, Offset more) to) async {
      await tester.pumpWidget(shell(const SizedBox(), 0));
      final more = tester.getCenter(find.byIcon(Icons.menu));
      final hand = await tester.startGesture(more);
      await tester.pump(kLongPressTimeout + const Duration(milliseconds: 50));
      await hand.moveTo(to(tester.getRect(find.byType(Material).last), more));
      await tester.pump();
      await hand.up();
      await tester.pump();
    }

    switchedToGroup = null;
    await holdAndRelease((list, more) => Offset(more.dx, list.bottom - 8 - 52 * 1.5));
    expect(switchedToGroup, 'g2');
    expect(find.text('Family'), findsNothing, reason: 'the list closes on release');

    switchedToGroup = null;
    await holdAndRelease((list, more) => more);
    expect(switchedToGroup, isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('money', (tester) async {
    await shoot(tester, 'money', () => shell(const MoneyPage(groupId: groupId), 2));
  });

  testWidgets('settle up', (tester) async {
    await shoot(tester, 'settle_up', () => shell(const MoneyPage(groupId: groupId), 2),
        then: () => tester.tap(find.text('Settle up')));
  });

  // After a settle-up the totals card can switch to every expense ever.
  testWidgets('settle up all time', (tester) async {
    await firestore.collection('groups').doc(groupId).update({
      'moneySettledAt': Timestamp.fromDate(DateTime.now().subtract(const Duration(days: 4))),
    });
    await shoot(tester, 'settle_up_all_time', () => shell(const MoneyPage(groupId: groupId), 2),
        then: () async {
          await tester.tap(find.text('Settle up'));
          for (var i = 0; i < 4; i++) {
            await tester.pump(const Duration(milliseconds: 500));
          }
          await tester.tap(find.byKey(const ValueKey('spending-period')));
          await tester.pump();
          await tester.pump(const Duration(seconds: 1));
          await tester.tap(find.text('All time').last);
          await tester.pump();
          await tester.pump(const Duration(seconds: 1));
          expect(find.descendant(of: find.byKey(const ValueKey('spending-period')), matching: find.text('All time')),
              findsOneWidget);
        });
  });

  // An expense that was edited twice, to see the edit history.
  testWidgets('entry detail with edits', (tester) async {
    final entries = firestore.collection('groups').doc(groupId).collection('money_entries');
    final groceries = (await entries.where('description', isEqualTo: 'Groceries Rewe').get()).docs.first;
    final now = DateTime.now();
    await groceries.reference.update({
      'edits': [
        {
          'at': Timestamp.fromDate(DateTime(now.year, now.month, now.day - 1, 18, 30)),
          'by': 'judith',
          'before': {
            'amount': 5800,
            'paidBy': {myUid: 5800},
            'owes': {myUid: 2900, 'judith': 2900},
          },
        },
        {
          'at': Timestamp.fromDate(DateTime(now.year, now.month, now.day, 9, 15)),
          'by': myUid,
          'before': {'description': 'Groceries', 'category': 'other', 'note': null},
        },
      ],
      'note': 'Including the deposit bottles',
      'updatedBy': myUid,
    });
    await shoot(tester, 'entry_detail', () => shell(const MoneyPage(groupId: groupId), 2),
        then: () async {
          await tester.tap(find.text('Groceries Rewe'));
          for (var i = 0; i < 4; i++) {
            await tester.pump(const Duration(milliseconds: 500));
          }
          // Down to the edit history at the bottom.
          await tester.drag(find.byType(Scrollable).last, const Offset(0, -2000));
        });
  });

  testWidgets('add expense', (tester) async {
    await shoot(tester, 'add_expense', () => shell(const MoneyPage(groupId: groupId), 2),
        then: () => tester.tap(find.text('Expense')));
  });

  testWidgets('meal plan settings', (tester) async {
    await shoot(
        tester,
        'meal_plan_settings',
        () => app(MealPlanSettingsPage(
              groupId: groupId,
              groupDoc: db.collection('groups').doc(groupId),
              startDate: today,
              maxDays: 7,
              access: access,
            )));
  });

  testWidgets('meal plan overview', (tester) async {
    await shoot(
        tester,
        'meal_plan_overview',
        () => app(MealPlanOverviewPage(
              groupId: groupId,
              groupDoc: db.collection('groups').doc(groupId),
              startDate: today,
              days: 4,
              people: 2,
              dietary: const [],
              styles: const [],
              notes: '',
              access: access,
              includeExtra: false,
              initialSlots: [
                for (var i = 0; i < 4; i++)
                  MealPlanSlot(
                    date: today.add(Duration(days: i)),
                    source: MealPlanSource.own,
                    recipeId: recipes[i].$1,
                    name: recipes[i].$2,
                    reason: 'Quick and uses what you already have.',
                    dietary: recipes[i].$3,
                  ),
              ],
            )));
  });

  testWidgets('swipe results', (tester) async {
    final groupDoc = db.collection('groups').doc(groupId);
    final session = SwipeSession.fromSnapshot(await groupDoc.collection('swipe_sessions').doc('s1').get());
    await shoot(tester, 'swipe_results',
        () => app(SwipeResultsView(groupDoc: groupDoc, session: session, readOnly: false)));
  });

  testWidgets('settings', (tester) async {
    await shoot(tester, 'settings', () => app(const SettingsPage(access: access)));
  });

  // Last in the file: the units it puts in the cache would otherwise change
  // how the screens above write their amounts.
  for (final lang in ['en', 'de']) {
    testWidgets('shopping item sheet ($lang)', (tester) async {
      for (final (id, en, de) in [('g', 'g', 'g'), ('pcs', 'pc', 'Stk.'), ('kg', 'kg', 'kg'), ('ml', 'ml', 'ml'), ('l', 'l', 'l')]) {
        UnitsCache.instance.putForTest(UnitModel(id, {
          'en': {'singular': en, 'plural': id == 'pcs' ? 'pcs' : en},
          'de': {'singular': de, 'plural': de},
        }, const {}));
      }
      await LanguageService.instance.setOverride(lang);
      addTearDown(() => LanguageService.instance.setOverride(null));

      // 400 g from the pasta planned for today, and 2 more that Judith added.
      final group = db.collection('groups').doc(groupId);
      await group.collection('shopping_list').doc('tomatoes').set({
        'ingredientId': '1',
        'displayName': lang == 'de' ? 'Tomaten' : 'Tomatoes',
        'description': lang == 'de' ? 'Reif, am Strauch' : 'Ripe, on the vine',
        'createdAt': Timestamp.fromDate(DateTime(2026, 12, 1)),
        'quantity': {'g': 400, 'pcs': 2},
        'doneAt': null,
        'category': 'fruits_and_vegetables',
        'manualQuantities': {
          'judith': {'pcs': 2},
        },
      });
      await group.collection('cooking_plan').add({
        'recipe': 'pasta',
        'servings': 2,
        'plannedFor': Timestamp.fromDate(today),
        'itemIds': ['tomatoes'],
        'quantities': [
          {'g': 400},
        ],
      });

      await shoot(tester, 'shopping_item_sheet_$lang', () => shell(const ShoppingListPage(groupId: groupId), 0),
          then: () async {
            await tester.tap(find.text(lang == 'de' ? 'Tomaten' : 'Tomatoes'));
            await tester.pump(const Duration(milliseconds: 500));
            await tester.tap(find.byType(TextField).at(1));
          });
    });

    testWidgets('update required ($lang)', (tester) async {
      await LanguageService.instance.setOverride(lang);
      addTearDown(() => LanguageService.instance.setOverride(null));
      await shoot(tester, 'update_required_$lang', () => app(const UpdateRequiredPage()), then: () => logoLoaded(tester));
      debugDisableShadows = true;
    });
  }

  testWidgets('update required (iOS)', (tester) async {
    // Built before the override, so the theme keeps Roboto (no SF font here).
    final theme = buildAppTheme(const Color(0xFF2E7D5B), Brightness.light);
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    await shoot(
        tester,
        'update_required_ios',
        () => MaterialApp(debugShowCheckedModeBanner: false, theme: theme, home: const UpdateRequiredPage()),
        then: () => logoLoaded(tester));
    debugDefaultTargetPlatformOverride = null;
    debugDisableShadows = true;
  });

  testWidgets('update required (dark)', (tester) async {
    await shoot(
        tester,
        'update_required_dark',
        () => MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: buildAppTheme(const Color(0xFF2E7D5B), Brightness.dark),
              home: const UpdateRequiredPage(),
            ),
        then: () => logoLoaded(tester));
    debugDisableShadows = true;
  });
}
