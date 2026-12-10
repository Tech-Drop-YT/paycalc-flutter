import 'package:flutter_test/flutter_test.dart';
import 'package:paycalc/core/engines/discount_engine.dart';

void main() {
  group('DiscountEngine.calculate', () {
    test('calculates single discount and sales tax accurately', () {
      final result = DiscountEngine.calculate(
        originalPrice: 100,
        discountPercent: 20,
        salesTaxPercent: 10,
      );

      expect(result.discountedPrice, closeTo(80, 1e-6));
      expect(result.totalSaved, closeTo(20, 1e-6));
      expect(result.taxAmount, closeTo(8, 1e-6));
      expect(result.finalPrice, closeTo(88, 1e-6));
      expect(result.effectiveDiscountPercent, closeTo(20, 1e-6));
    });

    test('applies stacked additional discount sequentially', () {
      final result = DiscountEngine.calculate(
        originalPrice: 200,
        discountPercent: 25,
        enableAdditionalDiscount: true,
        additionalDiscountPercent: 10,
        salesTaxPercent: 8,
      );

      // 200 * 0.75 = 150; 150 * 0.90 = 135; saved = 65 (32.5%)
      expect(result.discountedPrice, closeTo(135, 1e-6));
      expect(result.totalSaved, closeTo(65, 1e-6));
      expect(result.effectiveDiscountPercent, closeTo(32.5, 1e-6));
      expect(result.taxAmount, closeTo(10.8, 1e-6));
      expect(result.finalPrice, closeTo(145.8, 1e-6));
    });
  });
}
