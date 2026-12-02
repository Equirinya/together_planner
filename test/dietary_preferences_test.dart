import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:couple_planner/features/settings/dietary_preferences.dart';

void main() {
  group('dietary labels', () {
    test('canonicalDietaryLabel ignores case, spaces, hyphens and language', () {
      expect(canonicalDietaryLabel('gluten free'), 'Gluten-free');
      expect(canonicalDietaryLabel('Glutenfrei'), 'Gluten-free');
      expect(canonicalDietaryLabel('NUT-FREE'), 'Nut-free');
      expect(canonicalDietaryLabel('no shellfish'), isNull);
    });

    test('every preset has synonyms and an icon', () {
      for (final option in kDietaryOptions) {
        expect(dietarySynonyms(option), isNotEmpty, reason: option);
        expect(canonicalDietaryLabel(option), option);
        expect(dietaryTagIcon(option), isNotNull, reason: option);
      }
    });

    test('dietarySynonyms is case-insensitive and empty for unknown labels', () {
      expect(dietarySynonyms('low-carb'), {'lowcarb', 'kohlenhydratarm'});
      expect(dietarySynonyms('Spicy'), isEmpty);
    });

    test('dietaryTagIcon knows german tags', () {
      expect(dietaryTagIcon('vegetarisch'), dietaryTagIcon('Vegetarian'));
      expect(dietaryTagIcon('Spicy'), isNull);
    });
  });

  group('collapseDietaryLabels', () {
    test('keeps only the strictest of vegan, vegetarian, pescatarian', () {
      expect(
        collapseDietaryLabels(['Pescatarian', 'Vegetarian', 'Vegan', 'Gluten-free']),
        ['Vegan', 'Gluten-free'],
      );
      expect(collapseDietaryLabels(['Vegetarian', 'Pescatarian']), ['Vegetarian']);
    });

    test('matches across languages and keeps the original spelling', () {
      expect(collapseDietaryLabels(['vegetarisch', 'Vegan', 'Halal']), ['Vegan', 'Halal']);
      expect(collapseDietaryLabels(['Vegetarisch', 'Pescetarisch']), ['Vegetarisch']);
    });

    test('passes everything else through in order', () {
      expect(collapseDietaryLabels(['Kosher', 'no shellfish']), ['Kosher', 'no shellfish']);
      expect(collapseDietaryLabels([]), isEmpty);
    });
  });

  group('DietaryPreferencesSelector', () {
    Future<List<List<String>>> pump(WidgetTester tester, List<String> value,
        {bool allowCustomEntries = true}) async {
      final changes = <List<String>>[];
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: DietaryPreferencesSelector(
              value: value,
              onChanged: changes.add,
              allowCustomEntries: allowCustomEntries,
            ),
          ),
        ),
      ));
      return changes;
    }

    testWidgets('picking vegan drops the diets it implies', (tester) async {
      final changes = await pump(tester, ['Vegetarian', 'Halal']);
      await tester.tap(find.text('Vegan'));
      expect(changes.last, ['Halal', 'Vegan']);
    });

    testWidgets('tapping an implied diet switches down to it', (tester) async {
      final changes = await pump(tester, ['Vegan']);
      await tester.tap(find.text('Vegetarian'));
      expect(changes.last, ['Vegetarian']);
      await tester.tap(find.text('Pescatarian'));
      expect(changes.last, ['Pescatarian']);
    });

    testWidgets('tapping a selected diet removes it', (tester) async {
      final changes = await pump(tester, ['Kosher']);
      await tester.tap(find.text('Kosher'));
      expect(changes.last, isEmpty);
    });

    testWidgets('adds a custom entry once and can delete it', (tester) async {
      final changes = await pump(tester, []);
      await tester.enterText(find.byType(TextField), '  no shellfish ');
      await tester.tap(find.byTooltip('Add'));
      await tester.pump();
      expect(changes.last, ['no shellfish']);

      await tester.enterText(find.byType(TextField), 'No Shellfish');
      await tester.tap(find.byTooltip('Add'));
      expect(changes.length, 1);

      await tester.tap(find.byTooltip('Delete'));
      expect(changes.last, isEmpty);
    });

    testWidgets('hides custom entries where they cannot be honoured', (tester) async {
      await pump(tester, ['Vegan', 'no shellfish'], allowCustomEntries: false);
      expect(find.byType(TextField), findsNothing);
      expect(find.text('no shellfish'), findsNothing);
    });
  });
}
