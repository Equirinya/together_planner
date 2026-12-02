import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:couple_planner/features/money/services/money_format.dart';
import 'package:couple_planner/features/money/widgets/money_ui.dart';

/// Feeds [keystrokes] through the formatter one digit at a time, the way a
/// keyboard would, and returns what the field reads after each one.
List<String> _type(MinorUnitsFormatter formatter, String keystrokes) {
  final out = <String>[];
  var text = '';
  for (final key in keystrokes.split('')) {
    final next = text + key;
    text = formatter
        .formatEditUpdate(
          TextEditingValue(text: text),
          TextEditingValue(text: next),
        )
        .text;
    out.add(text);
  }
  return out;
}

void main() {
  group('MoneyFormat', () {
    test('formats euros with the european convention', () {
      // The separator is U+00A0, so the symbol can never wrap onto its own
      // line away from the number.
      expect(const MoneyFormat('EUR').format(1234567), '12.345,67\u00A0€');
      expect(const MoneyFormat('EUR').format(500), '5,00\u00A0€');
      expect(const MoneyFormat('EUR').format(0), '0,00\u00A0€');
    });

    test('formats dollars with the anglo convention', () {
      expect(const MoneyFormat('USD').format(1234567), '\$12,345.67');
    });

    test('handles currencies with no minor unit', () {
      expect(const MoneyFormat('JPY').decimals, 0);
      expect(const MoneyFormat('JPY').format(500), '¥500');
      expect(const MoneyFormat('JPY').toInput(500), '500');
    });

    test('falls back to the iso code for unknown currencies', () {
      expect(const MoneyFormat('XYZ').symbol, 'XYZ');
      expect(const MoneyFormat('XYZ').decimals, 2);
    });

    test('parses both separators', () {
      const eur = MoneyFormat('EUR');
      expect(eur.parse('12,50'), 1250);
      expect(eur.parse('12.50'), 1250);
      expect(eur.parse('1,5'), 150);
      expect(eur.parse('7'), 700);
    });

    test('reads a lone three-digit group as thousands', () {
      const eur = MoneyFormat('EUR');
      expect(eur.parse('1.000'), 100000);
      expect(eur.parse('1,000'), 100000);
      // With both separators present the last one is unambiguously decimal.
      expect(eur.parse('1.234,56'), 123456);
      expect(eur.parse('1,234.56'), 123456);
    });

    test('ignores symbols and spaces, and rejects nonsense', () {
      const eur = MoneyFormat('EUR');
      expect(eur.parse('€ 12,50'), 1250);
      expect(eur.parse(''), isNull);
      expect(eur.parse('abc'), isNull);
    });

    test('round-trips through toInput', () {
      const eur = MoneyFormat('EUR');
      for (final value in [0, 1, 99, 100, 505, 123456789]) {
        expect(eur.parse(eur.toInput(value)), value, reason: 'value $value');
      }
    });
  });

  group('SingleSeparatorFormatter', () {
    const eur = SingleSeparatorFormatter(separator: ',', decimals: 2);

    /// One keystroke: inserts [key] at the end of [before].
    String type(String before, String key) => eur
        .formatEditUpdate(
          TextEditingValue(text: before),
          TextEditingValue(
            text: before + key,
            selection: TextSelection.collapsed(offset: before.length + 1),
          ),
        )
        .text;

    test('a second separator replaces the first', () {
      // The comma you just typed is the decimal point.
      expect(type('12,50', ','), '1250,');
      expect(type('1,2', ','), '12,');
    });

    test('folds a typed dot onto the currency separator', () {
      expect(type('12', '.'), '12,');
      expect(type('5', ','), '5,');
    });

    test('a paste with several separators keeps the last', () {
      final value = eur.formatEditUpdate(
        const TextEditingValue(),
        const TextEditingValue(text: '1.234,56'),
      );
      expect(value.text, '1234,56');
    });

    test('drops anything that is not a digit or a separator', () {
      final value = eur.formatEditUpdate(
        const TextEditingValue(),
        const TextEditingValue(text: 'a1b2,c3d'),
      );
      expect(value.text, '12,3');
    });

    test('never shows more precision than it can save', () {
      expect(type('5,12', '3'), '5,12');
      final value = eur.formatEditUpdate(
        const TextEditingValue(),
        const TextEditingValue(text: '5,999999'),
      );
      expect(value.text, '5,99');
    });

    test('a currency with no minor unit takes no separator at all', () {
      const jpy = SingleSeparatorFormatter(separator: '.', decimals: 0);
      final value = jpy.formatEditUpdate(
        const TextEditingValue(),
        const TextEditingValue(text: '5,00'),
      );
      expect(value.text, '500');
    });

    test('what it leaves behind is always what MoneyFormat reads', () {
      const format = MoneyFormat('EUR');
      for (final raw in ['12,50', '1.234,56', '0,05', '7', '1,2,3', '9,999']) {
        final text = eur
            .formatEditUpdate(
              const TextEditingValue(),
              TextEditingValue(text: raw),
            )
            .text;
        expect(format.parse(text), isNotNull, reason: 'from "$raw"');
        // And the field can be re-read without changing.
        expect(
          eur
              .formatEditUpdate(
                const TextEditingValue(),
                TextEditingValue(text: text),
              )
              .text,
          text,
          reason: 'not stable for "$raw"',
        );
      }
    });
  });

  group('MinorUnitsFormatter', () {
    const eur = MinorUnitsFormatter(MoneyFormat('EUR'));

    test('fills from the right as digits are typed', () {
      // Typing "500" should walk 0,05 -> 0,50 -> 5,00.
      expect(_type(eur, '500'), ['0,05', '0,50', '5,00']);
    });

    test('keeps filling for larger amounts', () {
      expect(_type(eur, '12345').last, '123,45');
    });

    test('backspace walks back down', () {
      // The field holds "5,00"; deleting the last character leaves "5,0".
      final value = eur.formatEditUpdate(
        const TextEditingValue(text: '5,00'),
        const TextEditingValue(text: '5,0'),
      );
      expect(value.text, '0,50');
    });

    test('clearing the field leaves it empty so the hint shows', () {
      final value = eur.formatEditUpdate(
        const TextEditingValue(text: '0,05'),
        const TextEditingValue(text: ''),
      );
      expect(value.text, '');
    });

    test('ignores anything that is not a digit', () {
      final value = eur.formatEditUpdate(
        const TextEditingValue(text: ''),
        const TextEditingValue(text: 'a1b2c3'),
      );
      expect(value.text, '1,23');
    });

    test('leaves the caret at the end', () {
      final value = eur.formatEditUpdate(
        const TextEditingValue(text: '0,05'),
        const TextEditingValue(text: '0,050'),
      );
      expect(value.text, '0,50');
      expect(value.selection.baseOffset, value.text.length);
    });

    test('refuses a keystroke past the digit cap instead of dropping one', () {
      const long = '123456789012'; // 12 digits, the cap
      final at = eur.formatEditUpdate(
        const TextEditingValue(text: ''),
        const TextEditingValue(text: long),
      );
      expect(at.text, const MoneyFormat('EUR').toInput(123456789012));
      final over = eur.formatEditUpdate(
        TextEditingValue(text: at.text),
        TextEditingValue(text: '${at.text}9'),
      );
      expect(over.text, at.text);
    });

    test('works for a currency with no minor unit', () {
      const jpy = MinorUnitsFormatter(MoneyFormat('JPY'));
      expect(_type(jpy, '500'), ['5', '50', '500']);
    });

    test('what it produces is always what MoneyFormat reads back', () {
      const format = MoneyFormat('EUR');
      for (final digits in ['1', '10', '100', '1000', '99999']) {
        final text = eur
            .formatEditUpdate(
              const TextEditingValue(),
              TextEditingValue(text: digits),
            )
            .text;
        expect(format.parse(text), int.parse(digits), reason: 'digits $digits');
      }
    });
  });
}
