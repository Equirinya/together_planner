import 'package:flutter_test/flutter_test.dart';

import 'package:couple_planner/core/date_utils.dart';
import 'package:couple_planner/features/recipes/models/recipe_category.dart';
import 'package:couple_planner/features/recipes/services/meal_plan_service.dart';
import 'package:couple_planner/features/recipes/services/recipe_localization.dart';

void main() {
  group('localizeRecipeData', () {
    final recipe = {
      'name': 'Pancakes',
      'description': 'Fluffy',
      'tags': ['breakfast'],
      'servings': 2,
      'translations': {
        'de': {'name': 'Pfannkuchen', 'tags': ['Frühstück']},
      },
    };

    test('swaps in the translated fields that exist', () {
      final de = localizeRecipeData(recipe, 'de');
      expect(de['name'], 'Pfannkuchen');
      expect(de['tags'], ['Frühstück']);
      expect(de['description'], 'Fluffy');
      expect(de['servings'], 2);
    });

    test('falls back to the english base', () {
      expect(localizeRecipeData(recipe, 'en'), same(recipe));
      expect(localizeRecipeData(recipe, 'fr'), same(recipe));
      expect(localizeRecipeData({'name': 'Old recipe'}, 'de'), {'name': 'Old recipe'});
    });

    test('works the same for a single ingredient', () {
      final egg = {
        'displayName': 'Egg',
        'translations': {
          'de': {'displayName': 'Ei'},
        },
      };
      expect(localizeIngredientData(egg, 'de')['displayName'], 'Ei');
      expect(localizeIngredientData(egg, 'es')['displayName'], 'Egg');
    });
  });

  group('recipe category', () {
    test('only known keys count', () {
      expect(recipeCategoryOf(' dessert '), 'dessert');
      expect(recipeCategoryOf('Dessert'), isNull);
      expect(recipeCategoryOf(42), isNull);
    });

    test('every category has a label and unknown ones show a dash', () {
      for (final key in kRecipeCategories) {
        expect(kRecipeCategoryLabels[key], isNotNull, reason: key);
      }
      expect(recipeCategoryLabel('sauce'), 'Sauce & dip');
      expect(recipeCategoryLabel(null), '—');
    });
  });

  group('MealPlanSlot.fromJson', () {
    test('reads a generated day', () {
      final slot = MealPlanSlot.fromJson(DateTime(2026, 5, 1), {
        'source': 'public',
        'publicRecipeId': 'p1',
        'image': 'img.jpg',
        'name': 'Curry',
        'description': '  Mild  ',
        'reason': 'Quick',
        'dietary': ['Vegan'],
      });
      expect(slot.source, MealPlanSource.public);
      expect(slot.publicImage, 'img.jpg');
      expect(slot.description, 'Mild');
      expect(slot.dietary, ['Vegan']);
      expect(slot.removed, isFalse);
    });

    test('an unknown source is a new idea and a blank description is none', () {
      final slot = MealPlanSlot.fromJson(DateTime(2026, 5, 1), {'source': 'new', 'description': ' '});
      expect(slot.source, MealPlanSource.newIdea);
      expect(slot.description, isNull);
      expect(slot.name, '');
    });
  });

  group('getRelativeDateString', () {
    final now = DateTime.now();
    DateTime day(int offset) => DateTime(now.year, now.month, now.day + offset);

    test('names today, tomorrow and yesterday', () {
      expect(getRelativeDateString(day(0)), 'Today');
      expect(getRelativeDateString(day(1)), 'Tomorrow');
      expect(getRelativeDateString(day(-1)), 'Yesterday');
    });

    test('uses the weekday within the week ahead', () {
      const weekdays = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
      expect(getRelativeDateString(day(3)), weekdays[day(3).weekday - 1]);
    });

    test('late in the evening tomorrow is still tomorrow', () {
      final lateEvening = DateTime(2026, 12, 20, 23, 30);
      expect(getRelativeDateString(DateTime(2026, 12, 20), now: lateEvening), 'Today');
      expect(getRelativeDateString(DateTime(2026, 12, 21), now: lateEvening), 'Tomorrow');
      expect(getRelativeDateString(DateTime(2026, 12, 22), now: lateEvening), 'Tuesday');
      expect(getRelativeDateString(DateTime(2026, 12, 19), now: lateEvening), 'Yesterday');
    });

    test('a week ahead is a date, not today\'s weekday', () {
      final sundayNoon = DateTime(2026, 12, 20, 12);
      expect(getRelativeDateString(DateTime(2026, 12, 26), now: sundayNoon), 'Saturday');
      expect(getRelativeDateString(DateTime(2026, 12, 27), now: sundayNoon), '27/12');
    });

    test('a daylight saving change does not shift the days', () {
      // Clocks go forward on 28 March 2027 in Germany.
      final beforeChange = DateTime(2027, 3, 27, 23, 30);
      expect(getRelativeDateString(DateTime(2027, 3, 28), now: beforeChange), 'Tomorrow');
      expect(getRelativeDateString(DateTime(2027, 3, 29), now: beforeChange), 'Monday');
    });

    test('falls back to day/month further out', () {
      expect(getRelativeDateString(day(10)), '${day(10).day}/${day(10).month}');
      expect(getRelativeDateString(day(-5)), '${day(-5).day}/${day(-5).month}');
    });
  });
}
