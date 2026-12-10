import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/engines/salary_engine.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/number_formatter.dart';
import '../../shared/widgets/bento_card.dart';
import 'widgets/pay_breakdown_bar.dart';

/// Tab 2: Salary & Take-Home Pay Calculator with live conversions.
class SalaryScreen extends StatefulWidget {
  const SalaryScreen({super.key, this.currencySymbol = r'$'});

  /// Passed in so the screen rebuilds when the currency changes.
  final String currencySymbol;

  @override
  State<SalaryScreen> createState() => _SalaryScreenState();
}

class _SalaryScreenState extends State<SalaryScreen> {
  final TextEditingController _salaryController =
      TextEditingController(text: '5000');
  final TextEditingController _hoursController =
      TextEditingController(text: '40');
  final TextEditingController _daysController =
      TextEditingController(text: '5');
  final TextEditingController _taxController =
      TextEditingController(text: '15');
  final TextEditingController _bonusController =
      TextEditingController(text: '0');

  PayFrequency _frequency = PayFrequency.monthly;
  double _taxPercent = 15.0;

  static const List<double> _salaryPresets = [
    2500,
    5000,
    8000,
    60000,
    100000,
  ];

  @override
  void dispose() {
    _salaryController.dispose();
    _hoursController.dispose();
    _daysController.dispose();
    _taxController.dispose();
    _bonusController.dispose();
    super.dispose();
  }

  double _parseDouble(TextEditingController controller, [double fallback = 0]) {
    final cleaned = controller.text.replaceAll(',', '').trim();
    if (cleaned.isEmpty) return fallback;
    return double.tryParse(cleaned) ?? fallback;
  }

  void _onTaxSliderChanged(double value) {
    final rounded = (value * 2).round() / 2.0; // 0.5% increments
    setState(() {
      _taxPercent = rounded;
      _taxController.text = NumberFormatter.formatCompact(rounded);
    });
  }

  void _onTaxFieldChanged(String raw) {
    final parsed = double.tryParse(raw.replaceAll(',', '').trim());
    setState(() {
      if (parsed == null) {
        _taxPercent = 0.0;
      } else {
        _taxPercent = parsed.clamp(0.0, 50.0);
      }
    });
  }

  void _applyPreset(double amount) {
    setState(() {
      _salaryController.text = amount.toInt().toString();
      if (amount >= 30000 &&
          (_frequency == PayFrequency.hourly ||
              _frequency == PayFrequency.daily)) {
        _frequency = PayFrequency.annual;
      }
    });
  }

  Future<void> _copySummary(SalaryBreakdown breakdown) async {
    await Clipboard.setData(
      ClipboardData(text: breakdown.toClipboardSummary()),
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text('Salary summary copied to clipboard'),
          duration: Duration(seconds: 2),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final baseAmount = _parseDouble(_salaryController, 0);
    final hoursPerWeek = _parseDouble(_hoursController, 40);
    final daysPerWeek = _parseDouble(_daysController, 5);
    final bonus = _parseDouble(_bonusController, 0);

    final breakdown = SalaryEngine.calculate(
      baseAmount: baseAmount,
      frequency: _frequency,
      hoursPerWeek: hoursPerWeek,
      daysPerWeek: daysPerWeek,
      taxPercent: _taxPercent,
      monthlyBonus: bonus,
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
                // Highlighted Net Take-Home Hero Bento Card
                BentoCard(
                  isHighlighted: true,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Flexible(
                            child: Text(
                              'Net Take-Home Pay',
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.labelLarge?.copyWith(
                                color: theme.colorScheme.primary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Container(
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
                                'After ${NumberFormatter.formatCompact(breakdown.taxPercent)}% deductions',
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: theme.colorScheme.primary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: _HeroMetric(
                              label: 'Monthly Net',
                              value: NumberFormatter.formatCurrency(
                                breakdown.netMonthly,
                              ),
                              isPrimary: true,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _HeroMetric(
                              label: 'Annual Net',
                              value: NumberFormatter.formatCurrency(
                                breakdown.netAnnual,
                              ),
                              isPrimary: false,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // Visual Breakdown Bar Card (CustomPaint)
                BentoCard(
                  child: PayBreakdownBar(
                    netRatio: breakdown.netRatio,
                    netAnnual: breakdown.netAnnual,
                    deductionsAnnual: breakdown.deductionsAnnual,
                    taxPercent: breakdown.taxPercent,
                  ),
                ),
                const SizedBox(height: 14),

                // Inputs Bento Card
                BentoCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Compensation Inputs',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 14),
                      TextField(
                        controller: _salaryController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                        ],
                        decoration: InputDecoration(
                          labelText: 'Base Salary (${_frequency.label})',
                          prefixText: '${NumberFormatter.currencySymbol} ',
                          suffixIcon: IconButton(
                            tooltip: 'Clear salary',
                            icon: const Icon(Icons.clear_rounded, size: 18),
                            onPressed: () {
                              setState(() => _salaryController.clear());
                            },
                          ),
                        ),
                        onChanged: (_) => setState(() {}),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: _salaryPresets.map((preset) {
                          final selected = (baseAmount - preset).abs() < 0.001;
                          return ChoiceChip(
                            label: Text(
                              NumberFormatter.formatCurrency(
                                preset,
                                decimalDigits: 0,
                              ),
                            ),
                            selected: selected,
                            onSelected: (_) => _applyPreset(preset),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Pay Frequency',
                        style: theme.textTheme.labelLarge?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: PayFrequency.values.map((freq) {
                          return ChoiceChip(
                            label: Text(freq.label),
                            selected: _frequency == freq,
                            onSelected: (_) {
                              setState(() => _frequency = freq);
                            },
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _hoursController,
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
                                labelText: 'Hours / Week',
                              ),
                              onChanged: (_) => setState(() {}),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: TextField(
                              controller: _daysController,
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
                                labelText: 'Days / Week',
                              ),
                              onChanged: (_) => setState(() {}),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            flex: 3,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Tax / Deductions (${NumberFormatter.formatCompact(_taxPercent)}%)',
                                  style: theme.textTheme.labelLarge?.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                Slider(
                                  value: _taxPercent.clamp(0.0, 50.0),
                                  min: 0,
                                  max: 50,
                                  divisions: 100,
                                  onChanged: _onTaxSliderChanged,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 10),
                          SizedBox(
                            width: 96,
                            child: TextField(
                              controller: _taxController,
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
                                labelText: 'Tax %',
                                suffixText: '%',
                              ),
                              onChanged: _onTaxFieldChanged,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _bonusController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                        ],
                        decoration: InputDecoration(
                          labelText: 'Monthly Bonus / Allowance (Optional)',
                          prefixText: '${NumberFormatter.currencySymbol} ',
                        ),
                        onChanged: (_) => setState(() {}),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // Gross vs. Net Conversion Table Card
                BentoCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Pay Conversion Table',
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          FilledButton.tonalIcon(
                            onPressed: () => _copySummary(breakdown),
                            icon: const Icon(Icons.copy_rounded, size: 16),
                            label: const Text('Copy Summary'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      _ConversionTable(breakdown: breakdown),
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

class _HeroMetric extends StatelessWidget {
  const _HeroMetric({
    required this.label,
    required this.value,
    required this.isPrimary,
  });

  final String label;
  final String value;
  final bool isPrimary;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 4),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            value,
            style: (isPrimary
                    ? theme.textTheme.headlineMedium
                    : theme.textTheme.titleLarge)
                ?.copyWith(
              fontWeight: FontWeight.w800,
              color: isPrimary
                  ? theme.colorScheme.primary
                  : theme.colorScheme.onSurface,
            ),
          ),
        ),
      ],
    );
  }
}

class _ConversionTable extends StatelessWidget {
  const _ConversionTable({required this.breakdown});

  final SalaryBreakdown breakdown;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final rows = [
      ('Hourly', breakdown.grossHourly, breakdown.netHourly),
      ('Daily', breakdown.grossDaily, breakdown.netDaily),
      ('Weekly', breakdown.grossWeekly, breakdown.netWeekly),
      ('Bi-Weekly', breakdown.grossBiWeekly, breakdown.netBiWeekly),
      ('Monthly', breakdown.grossMonthly, breakdown.netMonthly),
      ('Yearly', breakdown.grossAnnual, breakdown.netAnnual),
    ];

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            children: [
              Expanded(
                flex: 3,
                child: Text(
                  'Period',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Expanded(
                flex: 4,
                child: Text(
                  'Gross',
                  textAlign: TextAlign.right,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Expanded(
                flex: 4,
                child: Text(
                  'Net',
                  textAlign: TextAlign.right,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        for (var i = 0; i < rows.length; i++) ...[
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Row(
              children: [
                Expanded(
                  flex: 3,
                  child: Text(
                    rows[i].$1,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Expanded(
                  flex: 4,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: Text(
                      NumberFormatter.formatCurrency(rows[i].$2),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
                Expanded(
                  flex: 4,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: Text(
                      NumberFormatter.formatCurrency(rows[i].$3),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (i < rows.length - 1) const Divider(height: 1),
        ],
      ],
    );
  }
}
