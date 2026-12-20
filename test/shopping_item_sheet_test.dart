import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:couple_planner/core/firebase.dart';
import 'package:couple_planner/features/ingredients/models/ingredients.dart';
import 'package:couple_planner/features/ingredients/services/units_cache.dart';
import 'package:couple_planner/features/shopping_list/widgets/item_sheet.dart';

void main() {
  setUp(() {
    firestore = FakeFirebaseFirestore();
    auth = MockFirebaseAuth(signedIn: true, mockUser: MockUser(uid: 'me'));
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (call) async => '/tmp',
    );
    for (final id in ['g', 'kg', 'pcs']) {
      UnitsCache.instance.putForTest(UnitModel(id, {'en': {'singular': id}}, const {}));
    }
  });

  Future<List<ShoppingItemChanges>> openAndClose(WidgetTester tester, Future<void> Function() edit,
      {Map<String, num> quantity = const {'g': 400, 'pcs': 2}}) async {
    final saved = <ShoppingItemChanges>[];
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: ShoppingItemSheet(
          item: {
            'id': 'i1',
            'ingredientId': '1',
            'displayName': 'Tomatoes',
            'description': '',
            'quantity': quantity,
          },
          groupId: 'g1',
          lang: 'en',
          onChanged: (c) async => saved.add(c),
          onOpenRecipe: (_) {},
        ),
      ),
    ));
    await tester.pump();
    await edit();
    // Closing the sheet is what saves it.
    await tester.pumpWidget(const SizedBox());
    return saved;
  }

  testWidgets('closing without a change saves nothing', (tester) async {
    expect(await openAndClose(tester, () async {}), isEmpty);
  });

  testWidgets('sends only what changed', (tester) async {
    final saved = await openAndClose(tester, () async {
      await tester.enterText(find.byType(TextField).first, '  Cherry tomatoes ');
      await tester.tap(find.byIcon(Icons.add).first); // 400 g goes up to 425 g
      await tester.pump();
    });
    expect(saved, hasLength(1));
    expect(saved.single.name, 'Cherry tomatoes');
    expect(saved.single.description, isNull);
    expect(saved.single.amounts, {'g': 425, 'pcs': 2});
  });

  testWidgets('an emptied name keeps the old one, a removed line drops its amount', (tester) async {
    final saved = await openAndClose(tester, () async {
      await tester.enterText(find.byType(TextField).first, '');
      await tester.tap(find.byIcon(Icons.close).last);
      await tester.pump();
    });
    expect(saved.single.name, isNull);
    expect(saved.single.amounts, {'g': 400});
  });

  testWidgets('steps like the quick editor: 950 g and one step up is 1 kg', (tester) async {
    final saved = await openAndClose(tester, () async {
      await tester.tap(find.byIcon(Icons.add));
      await tester.pump();
      expect(find.widgetWithText(TextField, '1'), findsOneWidget);
      expect(find.text('kg'), findsWidgets);
      await tester.tap(find.byIcon(Icons.remove));
      await tester.pump();
      expect(find.widgetWithText(TextField, '750'), findsOneWidget);
    }, quantity: {'g': 950});
    expect(saved.single.amounts, {'g': 750});
  });
}
