// The App Store and Play Store screenshots, drawn from an invented group, so
// they need no simulator, no test account and no network.
//
//   .github/scripts/screenshots.sh
//
// draws them into screenshots/en and screenshots/de and puts them into the
// store frames. The photos and icons are in test/screenshots/images: to change
// a dish's photo, replace the file there.
@Tags(['screenshots'])
library;

import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_core_platform_interface/test.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:couple_planner/core/firebase.dart';
import 'package:couple_planner/core/language.dart';
import 'package:couple_planner/core/widgets/storage_image.dart';
import 'package:couple_planner/features/ai/ai_access.dart';
import 'package:couple_planner/features/groups/pages/group_overview_page.dart';
import 'package:couple_planner/features/groups/pages/group_settings_page.dart';
import 'package:couple_planner/features/ingredients/models/ingredients.dart';
import 'package:couple_planner/features/ingredients/services/units_cache.dart';
import 'package:couple_planner/features/money/pages/money_page.dart';
import 'package:couple_planner/features/recipes/pages/meal_plan_flow.dart';
import 'package:couple_planner/features/recipes/pages/recipe_detail.dart';
import 'package:couple_planner/features/recipes/pages/recipe_page.dart';
import 'package:couple_planner/features/recipes/pages/swipe_to_plan_flow.dart';
import 'package:couple_planner/features/recipes/services/meal_plan_service.dart';
import 'package:couple_planner/features/recipes/services/swipe_session_service.dart';
import 'package:couple_planner/features/recipes/widgets/swipe_card.dart';
import 'package:couple_planner/features/settings/pages/dietary_preferences_page.dart';
import 'package:couple_planner/features/shopping_list/pages/shopping_list_page.dart';
import 'package:couple_planner/main.dart' show buildAppTheme;

import '../fake_app.dart';

const groupId = 'home';
const mia = 'mia'; // the signed-in user
const ben = 'ben';
const access = AiAccess(tier: AiAccess.tierHigher, mealPlannerGroupUnlocked: true);
final today = DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day);

/// The language being drawn, and the text for it.
String lang = 'en';
String t(String en, String de) => lang == 'de' ? de : en;

/// Screen sizes in points, pixels per point, and the space the system keeps
/// free at the top and bottom. frame_screenshots.py crops by the same values.
const devices = <String, ({Size size, double pixelRatio, double top, double bottom})>{
  'iphone': (size: Size(402, 874), pixelRatio: 3, top: 62, bottom: 34),
  'ipad': (size: Size(1032, 1376), pixelRatio: 2, top: 32, bottom: 20),
};

/// Photo file, English name, German name, diets, minutes. In grid order.
const recipes = [
  ('wraps', 'Chicken wraps', 'Hähnchen-Wraps', <String>[], 25),
  ('sushi', 'Sushi', 'Sushi', ['Vegan'], 45),
  ('buddha_bowl', 'Veggie Buddha bowl', 'Vegetarische Buddha Bowl', ['Vegan'], 35),
  ('lasagne', 'Lasagne', 'Lasagne', ['Vegetarian'], 75),
  ('gazpacho', 'Green gazpacho', 'Grüne Gazpacho', ['Vegan'], 15),
  ('burger', 'Veggie burger', 'Veggie-Burger', ['Vegetarian'], 30),
  ('tempeh', 'Tempeh larb', 'Tempeh Larb', ['Vegan'], 25),
  ('bircher', 'Bircher muesli with berries', 'Birchermüsli mit Beeren', ['Vegetarian'], 10),
  ('dumplings', 'Dumplings with chanterelles', 'Semmelknödel mit Pfifferlingen', ['Vegetarian'], 50),
  ('fried_rice', 'Pineapple fried rice', 'Ananas-Bratreis', <String>[], 30),
  ('beet_salad', 'Beetroot feta salad', 'Rote-Bete-Feta-Salat', ['Vegetarian'], 20),
  ('doner', 'Döner', 'Döner', <String>[], 40),
  ('bolognese', 'Lentil bolognese', 'Linsen-Bolognese', ['Vegan'], 35),
  ('red_cabbage_dumplings', 'Potato dumplings with red cabbage', 'Kartoffelklöße mit Rotkohl', ['Vegetarian'], 60),
];

/// Suggestions from the shared recipe collection, above the grid.
const suggestions = [
  ('watermelon_salad', 'Watermelon feta salad', 'Wassermelonen-Feta-Salat'),
  ('gyros', 'Portobello gyros', 'Portobello-Gyros'),
  ('kimchi_rice', 'Kimchi fried rice', 'Kimchi-Bratreis'),
];

/// Icon file, English name, German name, category, amount.
const shoppingList = [
  ('zucchini', 'Zucchini', 'Zucchini', 'fruits_and_vegetables', {'pcs': 1}),
  ('beetroot', 'Beetroot', 'Rote Bete', 'fruits_and_vegetables', {'g': 250}),
  ('avocado', 'Avocado', 'Avocado', 'fruits_and_vegetables', {'pcs': 2}),
  ('cucumber', 'Cucumber', 'Gurke', 'fruits_and_vegetables', {'pcs': 1}),
  ('milk', 'Milk', 'Milch', 'dairy_and_eggs', {'l': 1}),
  ('butter', 'Butter', 'Butter', 'dairy_and_eggs', {'g': 250}),
  ('feta', 'Feta', 'Feta', 'dairy_and_eggs', {'g': 150}),
  ('lasagne_sheets', 'Lasagne sheets', 'Lasagneplatten', 'grains_and_pasta', {'pcs': 12}),
  ('sushi_rice', 'Sushi rice', 'Sushireis', 'grains_and_pasta', {'g': 300}),
  ('tinned_tomatoes', 'Tinned tomatoes', 'Dosentomaten', 'canned_and_packaged_goods', {'g': 400}),
  ('nori', 'Nori sheets', 'Nori-Blätter', 'canned_and_packaged_goods', {'pcs': 4}),
  ('flour', 'Flour', 'Weizenmehl', 'baking_ingredients', {'g': 500}),
  ('honey', 'Honey', 'Honig', 'baking_ingredients', {'pcs': 1}),
  ('walnuts', 'Walnuts', 'Walnüsse', 'nuts_and_seeds', {'g': 30}),
];

Future<void> seed(FakeFirebaseFirestore db) async {
  final group = db.collection('groups').doc(groupId);
  for (final (uid, name) in [(mia, 'Mia'), (ben, 'Ben')]) {
    await group.collection('members').doc(uid).set({'role': 'admin', 'status': 'active'});
    await db.collection('users_public').doc(uid).set({'username': name});
  }
  await db.collection('users').doc(mia).set({
    'username': 'Mia',
    'dietaryPreferences': ['Vegetarian'],
  });
  for (final (id, name) in [(groupId, 'Mia & Ben'), ('flat', t('Our flat', 'WG Lindenstraße')), ('family', t('Family', 'Familie'))]) {
    await db.collection('groups').doc(id).set({'name': name});
    await db.collection('users').doc(mia).collection('groups').doc(id).set({'lastUsed': Timestamp.now()});
  }

  await group.set({
    'name': 'Mia & Ben',
    'enabledFeatures': ['shopping_list', 'recipes', 'money'],
    'currency': 'EUR',
  });

  // avatarVersion 0 would mean the icon is still being drawn.
  for (final f in Directory('test/screenshots/images/icons').listSync()) {
    final id = f.uri.pathSegments.last.split('.').first;
    await db.collection('ingredients').doc(id).set({'avatarVersion': 1});
  }

  final now = DateTime.now();
  for (final (i, (id, en, de, dietary, minutes)) in recipes.indexed) {
    await group.collection('recipes').doc(id).set({
      'name': t(en, de),
      'description': '',
      'creator': mia,
      'createdAt': Timestamp.fromDate(now.subtract(Duration(days: i))),
      'lastUsedAt': Timestamp.fromDate(now.subtract(Duration(days: i))),
      'time': minutes,
      'preparationTime': 20,
      'servings': 4,
      'tags': [if (id == 'sushi') t('Asian', 'Asiatisch')],
      'dietary': dietary,
      'images': ['recipes/$id.jpg'],
      'steps': [
        t('Cook the sushi rice as described on the packet, season it with rice vinegar and let it cool.',
            'Den Sushireis nach Packungsanleitung kochen, mit Reisessig verfeinern und abkühlen lassen.'),
        t('Cut the cucumber and avocado into thin strips.', 'Gurke und Avocado in dünne Streifen schneiden.'),
        t('Lay a nori sheet on a bamboo mat and spread the rice evenly, leaving the top edge free.',
            'Ein Nori-Blatt auf eine Bambusmatte legen und gleichmäßig mit Reis bedecken, den oberen Rand frei lassen.'),
        t('Place the cucumber and avocado across the rice.', 'Gurke und Avocado quer auf dem Reis verteilen.'),
        t('Roll it up tightly with the mat and seal the edge with a little water.',
            'Mithilfe der Matte straff aufrollen und das Ende mit etwas Wasser verschließen.'),
        t('Cut the roll with a sharp, damp knife and serve with soy sauce.',
            'Die Rolle mit einem scharfen, feuchten Messer in Scheiben schneiden und mit Sojasauce servieren.'),
      ],
    });
  }
  for (final (icon, en, de, note, quantity) in [
    ('avocado', 'Avocado', 'Avocado', t('ripe', 'reif'), {'pcs': 1}),
    ('cucumber', 'Cucumber', 'Gurke', '', {'pcs': 0.5}),
    ('sushi_rice', 'Sushi rice', 'Sushireis', '', {'g': 300}),
    ('nori', 'Nori sheets', 'Nori-Blätter', '', {'pcs': 4}),
    ('soy_sauce', 'Soy sauce', 'Sojasauce', '', null),
  ]) {
    await group.collection('recipes').doc('sushi').collection('ingredients').add({
      'ingredientId': icon,
      'displayName': t(en, de),
      'description': note,
      'quantity': quantity,
      'category': 'other',
    });
  }

  for (final (id, day) in [
    ('gazpacho', -1),
    ('burger', -1),
    ('lasagne', 0),
    ('beet_salad', 1),
    ('doner', 1),
  ]) {
    await group.collection('cooking_plan').add({
      'recipe': id,
      'servings': 2,
      'plannedFor': Timestamp.fromDate(today.add(Duration(days: day))),
      'itemIds': <String>[],
      'quantities': <Map<String, num>>[],
    });
  }

  for (final (i, (id, en, de)) in suggestions.indexed) {
    await db.collection('public_recipes').doc(id).set({
      'name': t(en, de),
      'image': 'recipes/$id.jpg',
      'tags': <String>[],
      'dietary': ['Vegetarian'],
      'languages': ['en', 'de'],
      'random': i / 10,
      'popularity': 10,
    });
  }

  for (final (i, (icon, en, de, category, quantity)) in shoppingList.indexed) {
    await group.collection('shopping_list').add({
      'ingredientId': icon,
      'displayName': t(en, de),
      'description': '',
      // Not newer than the last visit, so nothing is marked as new.
      'createdAt': Timestamp.fromDate(today.subtract(const Duration(days: 2)).add(Duration(seconds: i))),
      'quantity': quantity,
      'doneAt': null,
      'category': category,
    });
  }

  for (final (description, payer, amount, category, daysAgo) in [
    (t('Weekly shop', 'Wocheneinkauf'), mia, 6345, 'groceries', 0),
    (t('Pizza at Luigi\'s', 'Pizza bei Luigi'), ben, 3480, 'eatingOut', 1),
    (t('Train to Hamburg', 'Zug nach Hamburg'), mia, 5980, 'transport', 3),
    (t('Farmers\' market', 'Wochenmarkt'), ben, 2260, 'groceries', 4),
    (t('Electricity', 'Strom'), ben, 7400, 'utilities', 6),
    (t('Cinema tickets', 'Kinokarten'), mia, 2400, 'fun', 8),
    (t('Birthday present for Lea', 'Geburtstagsgeschenk für Lea'), mia, 4000, 'gifts', 10),
    (t('Bakery', 'Bäckerei'), ben, 1180, 'groceries', 11),
    (t('New frying pan', 'Neue Pfanne'), mia, 3990, 'home', 13),
  ]) {
    await group.collection('money_entries').add({
      'type': 'expense',
      'description': description,
      'amount': amount,
      'currency': 'EUR',
      'date': Timestamp.fromDate(today.subtract(Duration(days: daysAgo))),
      'paidBy': {payer: amount},
      'splitMode': 'equal',
      'splitInput': {mia: 1, ben: 1},
      'owes': {mia: amount ~/ 2, ben: amount - amount ~/ 2},
      'category': category,
      'createdAt': Timestamp.fromDate(now.subtract(Duration(days: daysAgo))),
      'createdBy': payer,
    });
  }
}

/// A vote on the next dinners, with a few recipes already swiped and the sushi
/// up next. Only for the swipe picture: it puts a badge on the recipes page.
Future<void> seedSwipeSession(DocumentReference<Map<String, dynamic>> group) async {
  final session = group.collection('swipe_sessions').doc('swipe');
  await session.set({
    'createdBy': ben,
    'status': 'collecting',
    'dates': [for (var d = 0; d < 4; d++) swipeDateKey(today.add(Duration(days: d)))],
    'people': 2,
    'participants': [mia, ben],
    'finished': <String>[],
    'deck': [
      for (final (id, en, de, dietary, minutes) in [recipes[1], ...recipes.where((r) => r.$1 != 'sushi')])
        {
          'cardId': 'own:$id',
          'source': 'own',
          'recipeId': id,
          'name': t(en, de),
          'image': 'recipes/$id.jpg',
          'dietary': dietary,
          'time': minutes,
        },
    ],
  });
  await session.collection('votes').doc(mia).set({
    'loves': ['own:lasagne'],
    'likes': ['own:wraps', 'own:burger'],
    'dislikes': ['own:tempeh'],
    'seen': ['own:lasagne', 'own:wraps', 'own:burger', 'own:tempeh'],
  });
}

/// The units the amounts above use.
void addUnits() {
  for (final (id, en, enPlural, de, dePlural) in [
    ('g', 'g', 'g', 'g', 'g'),
    ('l', 'l', 'l', 'l', 'l'),
    ('pcs', 'pc', 'pcs', 'Stk.', 'Stk.'),
  ]) {
    UnitsCache.instance.putForTest(UnitModel(id, {
      'en': {'singular': en, 'plural': enPlural},
      'de': {'singular': de, 'plural': dePlural},
    }, const {}));
  }
}

/// [page] inside the app, in the blue an iPhone gives it.
Widget app(Widget page) => MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(const Color(0xFF007AFF), Brightness.light).copyWith(platform: TargetPlatform.iOS),
      onGenerateRoute: (_) => null,
      // An empty page below it, so it gets its back arrow.
      onGenerateInitialRoutes: (_) => [
        MaterialPageRoute(builder: (_) => const SizedBox()),
        MaterialPageRoute(builder: (_) => page),
      ],
    );

/// [page] above the app's bottom bar. HomePage itself can't run in a test,
/// because it only loads groups on Android and iOS.
Widget tab(Widget page, int selectedIndex) => app(Builder(
      builder: (context) => Scaffold(
        bottomNavigationBar: MediaQuery(
          // Same trimming as _withTrimmedBottomInset in main.dart.
          data: MediaQuery.of(context).copyWith(
            padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom * 0.5 - 4),
          ),
          child: NavigationBar(
            height: 60,
            labelBehavior: NavigationDestinationLabelBehavior.alwaysHide,
            selectedIndex: selectedIndex,
            destinations: const [
              NavigationDestination(icon: Icon(Icons.shopping_bag), label: ''),
              NavigationDestination(icon: Icon(Icons.restaurant_menu), label: ''),
              NavigationDestination(icon: Icon(Icons.account_balance_wallet), label: ''),
              NavigationDestination(icon: Icon(Icons.menu), label: ''),
            ],
          ),
        ),
        body: SafeArea(child: page),
      ),
    ));

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  TestFirebaseCoreHostApi.setUp(FakeFirebaseCore());
  final cache = Directory.systemTemp.createTempSync('store_screenshots');
  final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  messenger.setMockMethodCallHandler(
    const MethodChannel('plugins.flutter.io/path_provider'),
    (call) async => cache.path,
  );

  setUpAll(() async {
    await Firebase.initializeApp();
    await loadFonts();
    addUnits();
    // Put the photos and icons where the app keeps its downloaded images.
    for (final (folder, storagePath, cacheKey) in [
      ('recipes', 'recipes', null),
      ('icons', 'ingredients', '1'),
      ('categories', 'categories', null),
    ]) {
      for (final f in Directory('test/screenshots/images/$folder').listSync().cast<File>()) {
        await StorageImageCache.instance
            .seed('$storagePath/${f.uri.pathSegments.last}', f.readAsBytesSync(), cacheKey: cacheKey);
      }
    }
  });
  tearDownAll(() => cache.deleteSync(recursive: true));

  late FakeFirebaseFirestore db;
  late DocumentReference<Map<String, dynamic>> group;

  /// Lets the page load, animate and decode its images. Images are decoded
  /// outside the test's clock, so they need real time to arrive.
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 500));
      await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 60)));
    }
    await tester.pump();
  }

  /// Draws [build] on every device in both languages. [then] can tap into a
  /// sub-screen first.
  void shoot(String name, Widget Function() build,
      {Future<void> Function()? prepare, Future<void> Function(WidgetTester tester)? then}) {
    for (final language in ['en', 'de']) {
      testWidgets('$name ($language)', (tester) async {
        messenger.setMockStreamHandler(
          const EventChannel('flutter_keyboard_visibility'),
          MockStreamHandler.inline(onListen: (_, __) {}),
        );
        SharedPreferences.setMockInitialValues({});
        lang = language;
        await LanguageService.instance.setOverride(language);
        db = FakeFirebaseFirestore();
        firestore = db;
        auth = MockFirebaseAuth(signedIn: true, mockUser: MockUser(uid: mia, displayName: 'Mia'));
        group = db.collection('groups').doc(groupId);
        await seed(db);
        await prepare?.call();

        addTearDown(tester.view.reset);
        debugDisableShadows = false;
        for (final MapEntry(key: device, value: d) in devices.entries) {
          tester.view.devicePixelRatio = d.pixelRatio;
          tester.view.physicalSize = d.size * d.pixelRatio;
          tester.view.padding = FakeViewPadding(top: d.top * d.pixelRatio, bottom: d.bottom * d.pixelRatio);
          await tester.pumpWidget(const SizedBox());
          await tester.pumpWidget(build());
          await settle(tester);
          if (then != null) {
            await then(tester);
            await settle(tester);
          }
          await expectLater(
              find.byType(MaterialApp), matchesGoldenFile('../../screenshots/$language/${device}_$name.png'));
        }
        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(seconds: 5));
        debugDisableShadows = true;
      });
    }
  }

  // ── In the stores (see CAPTIONS in frame_screenshots.py) ─────────────────

  shoot('shopping_list', () => tab(const ShoppingListPage(groupId: groupId), 0));

  shoot('recipe', () => tab(const RecipePage(groupId: groupId, shoppingListEnabled: true, access: access), 1));

  shoot('recipe_detail', () => app(const RecipeDetailPage(groupId: groupId, recipeId: 'sushi', access: access)));

  shoot(
      'smart_meal_plan',
      () => app(MealPlanOverviewPage(
            groupId: groupId,
            groupDoc: group,
            startDate: today,
            days: 5,
            people: 2,
            dietary: const [],
            styles: const [],
            notes: '',
            access: access,
            includeExtra: false,
            initialSlots: [
              for (final (i, (id, reason)) in [
                ('wraps', t('Haven\'t had this in a while', 'Gab es länger nicht mehr')),
                ('fried_rice', t('Something new to try', 'Mal etwas Neues')),
                ('bolognese', t('Quick after a long day', 'Schnell nach einem langen Tag')),
                ('sushi', t('You both love this one', 'Mögt ihr beide')),
                ('doner', t('Street food at home', 'Streetfood für zu Hause')),
              ].indexed)
                MealPlanSlot(
                  date: today.add(Duration(days: i)),
                  source: MealPlanSource.own,
                  recipeId: id,
                  name: recipes.where((r) => r.$1 == id).map((r) => t(r.$2, r.$3)).single,
                  reason: reason,
                ),
            ],
          )));

  // Taken mid-swipe, so the picture shows what the gesture does.
  shoot('swipe', () => app(SwipeToPlanFlow(groupDoc: group, sessionId: 'swipe')),
      prepare: () => seedSwipeSession(group), then: (tester) async {
    final center = tester.getCenter(find.byType(SwipeCardView).first);
    final finger = await tester.startGesture(center);
    addTearDown(finger.removePointer);
    for (var i = 1; i <= 5; i++) {
      await finger.moveTo(center + Offset(18.0 * i, -3.0 * i));
      await tester.pump(const Duration(milliseconds: 60));
    }
  });

  shoot('money', () => tab(const MoneyPage(groupId: groupId), 2));

  // ── Extra captures, not framed ───────────────────────────────────────────

  shoot('settle_up', () => tab(const MoneyPage(groupId: groupId), 2),
      then: (tester) => tester.tap(find.text(l10n.moneySettleUp)));

  shoot(
      'swipe_setup',
      () => app(MealPlanSettingsPage(
            groupId: groupId,
            groupDoc: group,
            startDate: today,
            maxDays: 7,
            access: access,
            mode: MealPlanMode.swipe,
          )));

  shoot(
      'more',
      () => app(GroupOverviewPage(
            groupIds: const [groupId],
            selectedGroup: groupId,
            onSelect: (_) {},
            aiAccess: access,
          )));

  shoot('group_settings', () => app(const GroupSettingsPage(groupId: groupId)));

  shoot('dietary_preferences', () => app(const DietaryPreferencesPage()));
}
