import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/engines/discount_engine.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/number_formatter.dart';
import '../../shared/widgets/bento_card.dart';

/// Tab 3: Discount & Sales Tax / VAT Calculator.
class DiscountScreen extends StatefulWidget {
  const DiscountScreen({super.key, this.currencySymbol = r'$'});

  /// Passed in so the screen rebuilds when the currency changes.
  final String currencySymbol;

  @override
  State<DiscountScreen> createState() => _DiscountScreenState();
}

class _DiscountScreenState extends State<DiscountScreen> {
  final TextEditingController _priceController =
      TextEditingController(text: '120');
  final TextEditingController _discountController =
      TextEditingController(text: '20');
  final TextEditingController _additionalDiscountController =
      TextEditingController(text: '10');
  final TextEditingController _taxController =
      TextEditingController(text: '8.5');

  bool _enableAdditionalDiscount = false;

  static const List<double> _quickDiscounts = [10, 15, 20, 25, 50];

  @override
  void dispose() {
    _priceController.dispose();
    _discountController.dispose();
    _additionalDiscountController.dispose();
    _taxController.dispose();
    super.dispose();
  }

  double _parse(TextEditingController controller) {
    final cleaned = controller.text.replaceAll(',', '').trim();
    if (cleaned.isEmpty) return 0;
    return double.tryParse(cleaned) ?? 0;
  }

  void _applyQuickDiscount(double percent) {
    setState(() {
      _discountController.text = NumberFormatter.formatCompact(percent);
    });
  }

  void _resetAll() {
    setState(() {
      _priceController.clear();
      _discountController.text = '0';
      _additionalDiscountController.text = '0';
      _taxController.text = '0';
      _enableAdditionalDiscount = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final originalPrice = _parse(_priceController);
    final discountPercent = _parse(_discountController);
    final additionalPercent = _parse(_additionalDiscountController);
    final salesTaxPercent = _parse(_taxController);

    final breakdown = DiscountEngine.calculate(
      originalPrice: originalPrice,
      discountPercent: discountPercent,
      enableAdditionalDiscount: _enableAdditionalDiscount,
      additionalDiscountPercent: additionalPercent,
      salesTaxPercent: salesTaxPercent,
    );

    return SafeArea(
      bottom: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 108),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Prominent Final Price Bento Card
                BentoCard(
                  isHighlighted: true,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Final Price to Pay',
                              style: theme.textTheme.labelLarge?.copyWith(
                                color: theme.colorScheme.primary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          if (breakdown.effectiveDiscountPercent > 0)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: AppTheme.emeraldAccent
                                    .withValues(alpha: 0.18),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                '${NumberFormatter.formatCompact(breakdown.effectiveDiscountPercent)}% off',
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: theme.colorScheme.primary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 180),
                        child: Align(
                          key: ValueKey(breakdown.finalPrice),
                          alignment: Alignment.centerLeft,
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              NumberFormatter.formatCurrency(
                                breakdown.finalPrice,
                              ),
                              style: theme.textTheme.displaySmall?.copyWith(
                                fontWeight: FontWeight.w800,
                                color: theme.colorScheme.primary,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'After discount: ${NumberFormatter.formatCurrency(breakdown.discountedPrice)} + tax',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                // Two-column Bento Summary: Total Saved & Tax Amount
                Row(
                  children: [
                    Expanded(
                      child: BentoCard(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Total Amount Saved',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 6),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                NumberFormatter.formatCurrency(
                                  breakdown.totalSaved,
                                ),
                                style: theme.textTheme.titleLarge?.copyWith(
                                  fontWeight: FontWeight.w800,
                                  color: theme.colorScheme.primary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: BentoCard(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Tax Amount (${NumberFormatter.formatCompact(salesTaxPercent.clamp(0.0, 100.0))}%)',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 6),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                NumberFormatter.formatCurrency(
                                  breakdown.taxAmount,
                                ),
                                style: theme.textTheme.titleLarge?.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // Inputs Bento Card
                BentoCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Pricing & Discounts',
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          OutlinedButton.icon(
                            onPressed: _resetAll,
                            icon: const Icon(Icons.refresh_rounded, size: 16),
                            label: const Text('Reset'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      TextField(
                        controller: _priceController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                        ],
                        decoration: InputDecoration(
                          labelText: 'Original Price',
                          prefixText: '${NumberFormatter.currencySymbol} ',
                          suffixIcon: IconButton(
                            tooltip: 'Clear price',
                            icon: const Icon(Icons.clear_rounded, size: 18),
                            onPressed: () {
                              setState(() => _priceController.clear());
                            },
                          ),
                        ),
                        onChanged: (_) => setState(() {}),
                      ),
                      const SizedBox(height: 14),
                      TextField(
                        controller: _discountController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                        ],
                        decoration: const InputDecoration(
                          labelText: 'Discount %',
                          suffixText: '%',
                        ),
                        onChanged: (_) => setState(() {}),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: _quickDiscounts.map((pct) {
                          final selected =
                              (discountPercent - pct).abs() < 0.001;
                          return ChoiceChip(
                            label: Text('${pct.toInt()}%'),
                            selected: selected,
                            onSelected: (_) => _applyQuickDiscount(pct),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Additional Discount %',
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  Text(
                                    'Stacked on discounted price',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: theme.colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Switch(
                              value: _enableAdditionalDiscount,
                              onChanged: (value) {
                                setState(
                                  () => _enableAdditionalDiscount = value,
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                      AnimatedSize(
                        duration: const Duration(milliseconds: 220),
                        curve: Curves.easeOutCubic,
                        child: _enableAdditionalDiscount
                            ? Padding(
                                padding: const EdgeInsets.only(top: 12),
                                child: TextField(
                                  controller: _additionalDiscountController,
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                                  inputFormatters: [
                                    FilteringTextInputFormatter.allow(
                                      RegExp(r'[0-9.]'),
                                    ),
                                  ],
                                  decoration: const InputDecoration(
                                    labelText: 'Extra Discount %',
                                    suffixText: '%',
                                  ),
                                  onChanged: (_) => setState(() {}),
                                ),
                              )
                            : const SizedBox.shrink(),
                      ),
                      const SizedBox(height: 14),
                      TextField(
                        controller: _taxController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                        ],
                        decoration: const InputDecoration(
                          labelText: 'Sales Tax / VAT %',
                          suffixText: '%',
                        ),
                        onChanged: (_) => setState(() {}),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
