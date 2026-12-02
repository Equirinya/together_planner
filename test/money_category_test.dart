import 'package:flutter_test/flutter_test.dart';

import 'package:couple_planner/features/money/models/money_category.dart';

void main() {
  group('guessMoneyCategory', () {
    test('matches plain english and german words', () {
      expect(guessMoneyCategory('Groceries'), 'groceries');
      expect(guessMoneyCategory('Einkauf'), 'groceries');
      expect(guessMoneyCategory('Dinner with Anna'), 'eatingOut');
      expect(guessMoneyCategory('Abendessen'), 'eatingOut');
      expect(guessMoneyCategory('Kino'), 'fun');
      expect(guessMoneyCategory('Apotheke'), 'health');
    });

    test('finds a keyword inside a german compound', () {
      expect(guessMoneyCategory('Wocheneinkauf'), 'groceries');
      expect(guessMoneyCategory('Supermarkteinkauf Samstag'), 'groceries');
      expect(guessMoneyCategory('Zahnarztrechnung'), 'health');
    });

    test('the longer keyword wins where two could match', () {
      // "baumarkt" contains "markt", which is groceries.
      expect(guessMoneyCategory('Baumarkt'), 'home');
      // "buchung" contains "buch", which is fun.
      expect(guessMoneyCategory('Buchung Hotel'), 'travel');
      // "gas station" beats the bare "gas" of a utility bill.
      expect(guessMoneyCategory('Gas station'), 'transport');
      expect(guessMoneyCategory('Gas'), 'utilities');
    });

    test('a document word does not hijack the compound it sits in', () {
      // "rechnung" and "ticket" are generic; the subject word wins.
      expect(guessMoneyCategory('Zahnarztrechnung'), 'health');
      expect(guessMoneyCategory('Stromrechnung'), 'utilities');
      expect(guessMoneyCategory('Hotelrechnung'), 'travel');
      expect(guessMoneyCategory('Kinoticket'), 'fun');
      // On their own they still mean what they say.
      expect(guessMoneyCategory('Rechnung'), 'utilities');
      expect(guessMoneyCategory('Ticket'), 'transport');
    });

    test('short keywords do not fire inside longer words', () {
      // "bar" is eating out, "Barbara" is a person.
      expect(guessMoneyCategory('Barbara'), isNull);
      // "eis" is ice cream, "Reis" is rice.
      expect(guessMoneyCategory('Reis'), isNull);
      // ...but on their own they still match.
      expect(guessMoneyCategory('Bar'), 'eatingOut');
      expect(guessMoneyCategory('Eis'), 'eatingOut');
    });

    test('plurals and compounds follow from the singular', () {
      // "baguette" covers "baguettes"; "brot" covers "Brötchen" once folded;
      // "ferien" covers "Ferienhaus". None of those need their own entry.
      expect(guessMoneyCategory('Baguettes'), 'groceries');
      expect(guessMoneyCategory('Brötchen'), 'groceries');
      expect(guessMoneyCategory('Ferienhaus'), 'travel');
      expect(guessMoneyCategory('Nudeln'), 'groceries');
      expect(guessMoneyCategory('EasyPark'), 'transport');
    });

    test('is case and umlaut insensitive', () {
      expect(guessMoneyCategory('BÄCKEREI'), 'groceries');
      expect(guessMoneyCategory('backerei'), 'groceries');
      expect(guessMoneyCategory('Gepäck'), 'travel');
    });

    test('returns null when nothing matches', () {
      expect(guessMoneyCategory(''), isNull);
      expect(guessMoneyCategory('   '), isNull);
      expect(guessMoneyCategory('Zzzz qqqq'), isNull);
      expect(guessMoneyCategory('12345'), isNull);
    });

    test('every keyword resolves to a real category', () {
      for (final key in kMoneyCategoryKeywords.keys) {
        expect(moneyCategory(key), isNotNull, reason: 'unknown category $key');
      }
    });

    test('every keyword actually matches itself', () {
      kMoneyCategoryKeywords.forEach((category, keywords) {
        for (final keyword in keywords) {
          expect(guessMoneyCategory(keyword), isNotNull,
              reason: '"$keyword" ($category) matches nothing');
        }
      });
    });
  });
}
