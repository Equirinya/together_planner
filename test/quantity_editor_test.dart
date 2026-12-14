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
      {Future<void> Function()? edit, bool close = true, num qty = 4002, String lang = 'en'}) async {
    final saved = <(String, num?)>[];
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: QuantityEditor(
          initialUnitId: 'g',
          initialQty: qty,
          lang: lang,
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

  testWidgets('shows a decimal comma in German and a point in English', (tester) async {
    await open(tester, qty: 1250, lang: 'de', close: false);
    expect(find.text('1,25'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await open(tester, qty: 1250, close: false);
    expect(find.text('1.25'), findsOneWidget);
  });

  testWidgets('reads a typed comma and steps on in comma form', (tester) async {
    final saved = await open(tester, qty: 1000, lang: 'de', edit: () async {
      await tester.enterText(find.byType(TextField), '1,5');
      await tester.tap(find.byIcon(Icons.add));
      await tester.pump();
      expect(find.text('1,75'), findsOneWidget);
    });
    expect(saved.last, ('kg', 1.75));
  });

  test('a number reads with a comma or a point, but only one of them', () {
    expect(parseDecimal('1,5'), 1.5);
    expect(parseDecimal('1.5'), 1.5);
    expect(parseDecimal('250'), 250);
    expect(parseDecimal(''), isNull);

    TextEditingValue type(String before, String after) => decimalInputFormatter.formatEditUpdate(
        TextEditingValue(text: before), TextEditingValue(text: after));
    expect(type('1', '1,').text, '1,');
    expect(type('1', '1.').text, '1.');
    expect(type('1,2', '1,2,').text, '1,2'); // a second comma is not taken
    expect(type('1,2', '1,2.').text, '1,2'); // nor a point after a comma
    expect(type('1.25', '1.250,').text, '1.25');
    expect(type('1', '1a').text, '1');
  });
}
