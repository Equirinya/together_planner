import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:couple_planner/core/firebase.dart';
import 'package:couple_planner/features/ingredients/models/ingredients.dart';
import 'package:couple_planner/features/ingredients/services/units_cache.dart';
import 'package:couple_planner/features/recipes/widgets/add_to_shopping_list_dialog.dart';
import 'package:couple_planner/l10n/app_localizations.dart';

UnitModel unit(String id) => UnitModel(id, {
      'en': {'singular': id, 'plural': id},
    }, {
      'en': [id],
    });

/// The ingredient avatars spin forever, so pumpAndSettle never returns.
Future<void> settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(seconds: 1));
}

void main() {
  setUp(() {
    for (final id in ['g', 'kg', 'pcs']) {
      UnitsCache.instance.putForTest(unit(id));
    }
  });
  tearDown(UnitsCache.instance.dispose);

  Future<void> openDialog(WidgetTester tester) async {
    final db = FakeFirebaseFirestore();
    firestore = db;
    final group = db.collection('groups').doc('g1');
    await tester.pumpWidget(MaterialApp(
      locale: const Locale('en'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: AddToShoppingListDialog(
          group: group,
          recipeId: 'r',
          planRef: group.collection('cooking_plan').doc('p'),
          baseServings: 2,
          preloadedRows: const [
            IngPreload('pasta', 'Pasta', '', {'g': 250}, true, '', 'g'),
            IngPreload('onion', 'Onion', '', {'pcs': 1}, true, '', 'pcs'),
          ],
        ),
      ),
    ));
    await tester.pump();
  }

  testWidgets('typing one amount scales the portions and every other amount', (tester) async {
    await openDialog(tester);
    expect(find.text('250 g'), findsOneWidget);

    await tester.longPress(find.text('2'));
    await settle(tester);
    final fields = find.byType(TextField);
    expect(tester.widget<TextField>(fields.at(0)).controller!.text, '2'); // portions
    expect(tester.widget<TextField>(fields.at(1)).controller!.text, '250'); // pasta, g

    await tester.enterText(fields.at(1), '1000');
    await tester.pump();
    expect(tester.widget<TextField>(fields.at(0)).controller!.text, '8');
    expect(tester.widget<TextField>(fields.at(2)).controller!.text, '4'); // onions

    await tester.tap(find.text('Done'));
    await settle(tester);
    expect(find.text('8'), findsOneWidget);
    expect(find.text('1 kg'), findsOneWidget);
    expect(find.text('4 pcs'), findsOneWidget);
  });

  testWidgets('typing the portions scales every amount', (tester) async {
    await openDialog(tester);
    await tester.tap(find.text('2'));
    await settle(tester);
    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), '3');
    await tester.pump();
    expect(tester.widget<TextField>(fields.at(1)).controller!.text, '375');

    await tester.tap(find.text('Done'));
    await settle(tester);
    expect(find.text('375 g'), findsOneWidget);
  });
}
