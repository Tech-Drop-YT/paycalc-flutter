/// Computed breakdown for a retail discount and sales tax calculation.
class DiscountBreakdown {
  const DiscountBreakdown({
    required this.originalPrice,
    required this.discountedPrice,
    required this.totalSaved,
    required this.effectiveDiscountPercent,
    required this.taxAmount,
    required this.finalPrice,
  });

  final double originalPrice;
  final double discountedPrice;
  final double totalSaved;
  final double effectiveDiscountPercent;
  final double taxAmount;
  final double finalPrice;
}

/// Pure-Dart discount and sales tax / VAT calculator engine.
class DiscountEngine {
  DiscountEngine._();

  static DiscountBreakdown calculate({
    required double originalPrice,
    required double discountPercent,
    bool enableAdditionalDiscount = false,
    double additionalDiscountPercent = 0,
    required double salesTaxPercent,
  }) {
    final safePrice =
        originalPrice.isFinite && originalPrice > 0 ? originalPrice : 0.0;
    final safeDiscount =
        discountPercent.isFinite ? discountPercent.clamp(0.0, 100.0) : 0.0;
    final safeAdditional =
        enableAdditionalDiscount && additionalDiscountPercent.isFinite
            ? additionalDiscountPercent.clamp(0.0, 100.0)
            : 0.0;
    final safeTax =
        salesTaxPercent.isFinite ? salesTaxPercent.clamp(0.0, 100.0) : 0.0;

    final afterFirst = safePrice * (1.0 - safeDiscount / 100.0);
    final discountedPrice = afterFirst * (1.0 - safeAdditional / 100.0);
    final totalSaved = (safePrice - discountedPrice).clamp(0.0, safePrice);
    final taxAmount = discountedPrice * (safeTax / 100.0);
    final finalPrice = discountedPrice + taxAmount;
    final effectivePercent =
        safePrice > 0 ? (totalSaved / safePrice) * 100.0 : 0.0;

    return DiscountBreakdown(
      originalPrice: safePrice,
      discountedPrice: discountedPrice,
      totalSaved: totalSaved,
      effectiveDiscountPercent: effectivePercent,
      taxAmount: taxAmount,
      finalPrice: finalPrice,
    );
  }
}
