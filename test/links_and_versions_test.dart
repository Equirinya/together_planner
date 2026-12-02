import 'package:flutter_test/flutter_test.dart';

import 'package:couple_planner/core/language.dart';
import 'package:couple_planner/core/version_gate.dart';
import 'package:couple_planner/features/groups/invite_links.dart';

void main() {
  group('invite links', () {
    test('a built link parses back to the same ids', () {
      final link = buildInviteLink('group1', 'invite1');
      expect(parseInviteUri(Uri.parse(link)), (groupId: 'group1', inviteId: 'invite1'));
    });

    test('the app scheme is accepted too', () {
      expect(
        parseInviteUri(Uri.parse('coupleplanner://join?g=a&i=b')),
        (groupId: 'a', inviteId: 'b'),
      );
    });

    test('rejects links with missing ids or for something else', () {
      expect(parseInviteUri(Uri.parse('coupleplanner://join?g=a')), isNull);
      expect(parseInviteUri(Uri.parse('coupleplanner://join?g=a&i=')), isNull);
      expect(parseInviteUri(Uri.parse('coupleplanner://recipe?g=a&i=b')), isNull);
    });
  });

  group('recipe share links', () {
    test('a group recipe link parses back to the same ids', () {
      final link = buildRecipeShareLink('group1', 'recipe1');
      expect(parseRecipeShareUri(Uri.parse(link)), (groupId: 'group1', recipeId: 'recipe1'));
      expect(parsePublicRecipeShareUri(Uri.parse(link)), isNull);
    });

    test('a public recipe link parses back to its id', () {
      final link = buildPublicRecipeShareLink('pub1');
      expect(parsePublicRecipeShareUri(Uri.parse(link)), 'pub1');
      expect(parseRecipeShareUri(Uri.parse(link)), isNull);
    });

    test('the app scheme is accepted too', () {
      expect(parsePublicRecipeShareUri(Uri.parse('coupleplanner://recipe?p=x')), 'x');
      expect(
        parseRecipeShareUri(Uri.parse('coupleplanner://recipe?g=a&r=b')),
        (groupId: 'a', recipeId: 'b'),
      );
    });

    test('an invite link is not a recipe link', () {
      final invite = Uri.parse(buildInviteLink('g', 'i'));
      expect(parseRecipeShareUri(invite), isNull);
      expect(parsePublicRecipeShareUri(invite), isNull);
    });
  });

  group('compareVersions', () {
    test('compares each part numerically', () {
      expect(compareVersions('1.2.10', '1.2.9'), greaterThan(0));
      expect(compareVersions('1.9.0', '1.10.0'), lessThan(0));
      expect(compareVersions('2.0.0', '2.0.0'), 0);
    });

    test('ignores the build number and treats missing parts as zero', () {
      expect(compareVersions('1.2.7+42', '1.2.7+1'), 0);
      expect(compareVersions('1.2', '1.2.0'), 0);
      expect(compareVersions('1.2', '1.2.1'), lessThan(0));
    });

    test('never throws on junk', () {
      expect(compareVersions('', '0.0.0'), 0);
      expect(compareVersions('abc', '1.0.0'), lessThan(0));
      expect(compareVersions('1.3.1-beta', '1.3.1'), 0);
    });
  });

  group('language', () {
    test('sanitizeLang keeps a bare two-letter code', () {
      expect(sanitizeLang('de_DE'), 'de');
      expect(sanitizeLang('EN-us'), 'en');
      expect(sanitizeLang(''), 'en');
      expect(sanitizeLang('1x'), 'en');
    });

    test('every language code is unique and well-formed', () {
      final codes = kLanguages.map((l) => l.code).toList();
      expect(codes.toSet().length, codes.length);
      for (final code in codes) {
        expect(sanitizeLang(code), code);
      }
    });

    test('languageOptionFor finds a language or returns null', () {
      expect(languageOptionFor('de')?.english, 'German');
      expect(languageOptionFor('xx'), isNull);
    });
  });
}
