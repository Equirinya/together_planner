import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:couple_planner/features/ingredients/models/ingredients.dart';
import 'package:couple_planner/features/ingredients/services/units_cache.dart';
import 'package:couple_planner/features/ingredients/widgets/quantity_editor.dart';

UnitModel unit(String id) => UnitModel(id, {
      'en': {'singular': id, 'plural': id},
    }, {
      'en': [id],
    });

void main() {
  setUp(() {
    // No keyboard in a test, so its visibility stream never reports anything.
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockStreamHandler(
      const EventChannel('flutter_keyboard_visibility'),
      MockStreamHandler.inline(onListen: (_, __) {}),
    );
    for (final id in ['g', 'kg', 'pcs']) {
      UnitsCache.instance.putForTest(unit(id));
    }
  });
  tearDown(UnitsCache.instance.dispose);

  Future<List<(String, num?)>> open(WidgetTester tester,
      {Future<void> Function()? edit, bool close = true}) async {
    final saved = <(String, num?)>[];
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: QuantityEditor(
          initialUnitId: 'g',
          initialQty: 4002,
          lang: 'en',
          onChanged: (unitId, qty) async => saved.add((unitId, qty)),
        ),
      ),
    ));
    if (edit != null) await edit();
    if (close) await tester.pumpWidget(const SizedBox()); // closes the editor
    return saved;
  }

  testWidgets('opens on the amount the list shows, 4 kg rather than 4002 g', (tester) async {
    await open(tester, close: false);
    expect(find.text('4'), findsOneWidget);
    expect(find.text('kg'), findsOneWidget);
  });

  testWidgets('saves nothing when nothing was changed', (tester) async {
    expect(await open(tester), isEmpty);
  });

  testWidgets('saves what was typed, in the unit shown', (tester) async {
    final saved = await open(tester, edit: () => tester.enterText(find.byType(TextField), '5'));
    expect(saved.last, ('kg', 5));
  });

  testWidgets('+ steps like the plan dialog: 4 kg to 4.25 kg', (tester) async {
    final saved = await open(tester, edit: () async {
      await tester.tap(find.byIcon(Icons.add));
      await tester.pump();
    });
    expect(saved.last, ('kg', 4.25));
  });
}
