import 'package:flutter_test/flutter_test.dart';
import 'package:paycalc/core/engines/calculator_engine.dart';

void main() {
  group('CalculatorEngine.evaluate', () {
    test('respects operator precedence and parentheses', () {
      expect(CalculatorEngine.evaluate('2 + 3 * 4').value, 14.0);
      expect(CalculatorEngine.evaluate('(2 + 3) * 4').value, 20.0);
      expect(CalculatorEngine.evaluate('10 - 2 × 3 + 8 ÷ 4').value, 6.0);
      expect(
        CalculatorEngine.evaluate('((15 + 5) * 2 - 10) / 3').value,
        10.0,
      );
    });

    test('handles unary operators and implicit multiplication', () {
      expect(CalculatorEngine.evaluate('-5 + 3').value, -2.0);
      expect(CalculatorEngine.evaluate('5 * -2').value, -10.0);
      expect(CalculatorEngine.evaluate('2(3 + 4)').value, 14.0);
      expect(CalculatorEngine.evaluate('(2 + 1)(3 + 2)').value, 15.0);
    });

    test('handles percentages and decimals cleanly', () {
      expect(CalculatorEngine.evaluate('50%').value, closeTo(0.5, 1e-12));
      expect(
          CalculatorEngine.evaluate('200 * 15%').value, closeTo(30.0, 1e-12));
      expect(CalculatorEngine.evaluate('0.1 + 0.2').formattedValue, '0.3');
      expect(CalculatorEngine.evaluate('.5 * 4').value, 2.0);
    });

    test('uses phone-style percentages for addition and subtraction', () {
      expect(CalculatorEngine.evaluate('200 + 10%').value, closeTo(220, 1e-9));
      expect(CalculatorEngine.evaluate('200 - 25%').value, closeTo(150, 1e-9));
      expect(
        CalculatorEngine.evaluate('(100 + 50%) × 2').value,
        closeTo(300, 1e-9),
      );
      // Percent combined with multiplication keeps the plain x/100 meaning.
      expect(
          CalculatorEngine.evaluate('10 + 200 × 5%').value, closeTo(20, 1e-9));
      expect(
          CalculatorEngine.evaluate('50 + 10%%').value, closeTo(50.05, 1e-9));
    });

    test('formats large numbers without crashing', () {
      final result = CalculatorEngine.evaluate('1000000 * 1000000');
      expect(result.isSuccess, isTrue);
      expect(result.value, 1e12);
      expect(result.formattedValue, '1e+12');
    });

    test('handles division by zero gracefully', () {
      final direct = CalculatorEngine.evaluate('10 / 0');
      expect(direct.isError, isTrue);
      expect(direct.errorMessage, 'Cannot divide by zero');

      final nested = CalculatorEngine.evaluate('25 ÷ (5 - 5)');
      expect(nested.isError, isTrue);
      expect(nested.errorMessage, 'Cannot divide by zero');
    });

    test('handles malformed or empty expressions gracefully', () {
      expect(CalculatorEngine.evaluate('').isError, isTrue);
      expect(CalculatorEngine.evaluate('()').isError, isTrue);
      expect(CalculatorEngine.evaluate('5 +').isError, isTrue);
      expect(CalculatorEngine.evaluate('2..5 + 1').isError, isTrue);
      expect(CalculatorEngine.evaluate('5 + )').isError, isTrue);
    });

    test('supports auto-closing parentheses for live preview', () {
      final preview = CalculatorEngine.preview('(12 + 8');
      expect(preview, isNotNull);
      expect(preview!.isSuccess, isTrue);
      expect(preview.value, 20.0);

      expect(CalculatorEngine.preview('12 +'), isNull);
      expect(CalculatorEngine.preview('42'), isNull);
      expect(CalculatorEngine.preview('9 / 0')?.errorMessage,
          'Cannot divide by zero');
    });
  });

  group('CalculatorEngine.toggleSign', () {
    test('toggles sign on standalone and trailing numbers', () {
      expect(CalculatorEngine.toggleSign(''), '-');
      expect(CalculatorEngine.toggleSign('25'), '-25');
      expect(CalculatorEngine.toggleSign('-25'), '25');
      expect(CalculatorEngine.toggleSign('10+25'), '10+(-25)');
      expect(CalculatorEngine.toggleSign('10+(-25)'), '10+25');
    });
  });
}
