import '../utils/number_formatter.dart';

/// Supported input and conversion pay frequencies.
enum PayFrequency {
  hourly('Hourly', 'Hr'),
  daily('Daily', 'Day'),
  weekly('Weekly', 'Wk'),
  biWeekly('Bi-Weekly', '2 Wk'),
  monthly('Monthly', 'Mo'),
  annual('Annual', 'Yr');

  const PayFrequency(this.label, this.shortLabel);

  final String label;
  final String shortLabel;
}

/// Complete gross and net salary breakdown across all pay frequencies.
class SalaryBreakdown {
  const SalaryBreakdown({
    required this.grossHourly,
    required this.grossDaily,
    required this.grossWeekly,
    required this.grossBiWeekly,
    required this.grossMonthly,
    required this.grossAnnual,
    required this.netHourly,
    required this.netDaily,
    required this.netWeekly,
    required this.netBiWeekly,
    required this.netMonthly,
    required this.netAnnual,
    required this.deductionsMonthly,
    required this.deductionsAnnual,
    required this.taxPercent,
    required this.hoursPerWeek,
    required this.daysPerWeek,
  });

  final double grossHourly;
  final double grossDaily;
  final double grossWeekly;
  final double grossBiWeekly;
  final double grossMonthly;
  final double grossAnnual;

  final double netHourly;
  final double netDaily;
  final double netWeekly;
  final double netBiWeekly;
  final double netMonthly;
  final double netAnnual;

  final double deductionsMonthly;
  final double deductionsAnnual;
  final double taxPercent;
  final double hoursPerWeek;
  final double daysPerWeek;

  /// Ratio of net take-home pay to gross pay (0.0 to 1.0).
  double get netRatio {
    if (grossAnnual <= 0) return 1.0;
    return (netAnnual / grossAnnual).clamp(0.0, 1.0);
  }

  /// Ratio of deductions to gross pay (0.0 to 1.0).
  double get deductionsRatio => (1.0 - netRatio).clamp(0.0, 1.0);

  /// Formats a clean plain-text summary suitable for sharing or clipboard copy.
  String toClipboardSummary() {
    return '''
PayCalc Salary Summary
----------------------
Net Monthly Take-Home: ${NumberFormatter.formatCurrency(netMonthly)}
Net Annual Take-Home:  ${NumberFormatter.formatCurrency(netAnnual)}
Gross Annual Total:    ${NumberFormatter.formatCurrency(grossAnnual)}
Deductions (${NumberFormatter.formatCompact(taxPercent)}%):     ${NumberFormatter.formatCurrency(deductionsAnnual)}/yr (${NumberFormatter.formatCurrency(deductionsMonthly)}/mo)

Breakdown (Gross -> Net)
Hourly:    ${NumberFormatter.formatCurrency(grossHourly)} -> ${NumberFormatter.formatCurrency(netHourly)}
Daily:     ${NumberFormatter.formatCurrency(grossDaily)} -> ${NumberFormatter.formatCurrency(netDaily)}
Weekly:    ${NumberFormatter.formatCurrency(grossWeekly)} -> ${NumberFormatter.formatCurrency(netWeekly)}
Bi-Weekly: ${NumberFormatter.formatCurrency(grossBiWeekly)} -> ${NumberFormatter.formatCurrency(netBiWeekly)}
Monthly:   ${NumberFormatter.formatCurrency(grossMonthly)} -> ${NumberFormatter.formatCurrency(netMonthly)}
Yearly:    ${NumberFormatter.formatCurrency(grossAnnual)} -> ${NumberFormatter.formatCurrency(netAnnual)}
'''
        .trim();
  }
}

/// Pure-Dart salary and take-home pay conversion engine.
class SalaryEngine {
  SalaryEngine._();

  static const double weeksPerYear = 52.0;
  static const double biWeeksPerYear = 26.0;
  static const double monthsPerYear = 12.0;

  /// Computes gross and net pay across all frequencies.
  ///
  /// Uses a 52-week work year, clamps [taxPercent] to `0..50`, and safely
  /// guards against zero or negative inputs without throwing.
  static SalaryBreakdown calculate({
    required double baseAmount,
    required PayFrequency frequency,
    double hoursPerWeek = 40,
    double daysPerWeek = 5,
    double taxPercent = 15,
    double monthlyBonus = 0,
  }) {
    final safeBase = baseAmount.isFinite && baseAmount > 0 ? baseAmount : 0.0;
    final safeHours =
        hoursPerWeek.isFinite && hoursPerWeek > 0 ? hoursPerWeek : 0.0;
    final safeDays = daysPerWeek.isFinite && daysPerWeek > 0 ? daysPerWeek : 0.0;
    final safeTax =
        taxPercent.isFinite ? taxPercent.clamp(0.0, 50.0) : 0.0;
    final safeBonus =
        monthlyBonus.isFinite && monthlyBonus > 0 ? monthlyBonus : 0.0;

    final double baseAnnual = switch (frequency) {
      PayFrequency.hourly => safeBase * safeHours * weeksPerYear,
      PayFrequency.daily => safeBase * safeDays * weeksPerYear,
      PayFrequency.weekly => safeBase * weeksPerYear,
      PayFrequency.biWeekly => safeBase * biWeeksPerYear,
      PayFrequency.monthly => safeBase * monthsPerYear,
      PayFrequency.annual => safeBase,
    };

    final grossAnnual = baseAnnual + (safeBonus * monthsPerYear);
    final taxFraction = safeTax / 100.0;
    final deductionsAnnual = grossAnnual * taxFraction;
    final netAnnual = grossAnnual - deductionsAnnual;

    final annualHours = safeHours * weeksPerYear;
    final annualDays = safeDays * weeksPerYear;

    return SalaryBreakdown(
      grossHourly: annualHours > 0 ? grossAnnual / annualHours : 0.0,
      grossDaily: annualDays > 0 ? grossAnnual / annualDays : 0.0,
      grossWeekly: grossAnnual / weeksPerYear,
      grossBiWeekly: grossAnnual / biWeeksPerYear,
      grossMonthly: grossAnnual / monthsPerYear,
      grossAnnual: grossAnnual,
      netHourly: annualHours > 0 ? netAnnual / annualHours : 0.0,
      netDaily: annualDays > 0 ? netAnnual / annualDays : 0.0,
      netWeekly: netAnnual / weeksPerYear,
      netBiWeekly: netAnnual / biWeeksPerYear,
      netMonthly: netAnnual / monthsPerYear,
      netAnnual: netAnnual,
      deductionsMonthly: deductionsAnnual / monthsPerYear,
      deductionsAnnual: deductionsAnnual,
      taxPercent: safeTax,
      hoursPerWeek: safeHours,
      daysPerWeek: safeDays,
    );
  }
}
