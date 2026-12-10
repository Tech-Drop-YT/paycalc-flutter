import 'package:flutter_test/flutter_test.dart';
import 'package:paycalc/core/engines/salary_engine.dart';

void main() {
  group('SalaryEngine.calculate', () {
    test('converts monthly salary with 15% tax accurately', () {
      final result = SalaryEngine.calculate(
        baseAmount: 5000,
        frequency: PayFrequency.monthly,
        hoursPerWeek: 40,
        daysPerWeek: 5,
        taxPercent: 15,
        monthlyBonus: 0,
      );

      expect(result.grossAnnual, closeTo(60000, 1e-6));
      expect(result.grossMonthly, closeTo(5000, 1e-6));
      expect(result.deductionsAnnual, closeTo(9000, 1e-6));
      expect(result.netAnnual, closeTo(51000, 1e-6));
      expect(result.netMonthly, closeTo(4250, 1e-6));
      expect(result.netBiWeekly, closeTo(51000 / 26, 1e-6));
      expect(result.netWeekly, closeTo(51000 / 52, 1e-6));
      expect(result.netDaily, closeTo(51000 / (5 * 52), 1e-6));
      expect(result.netHourly, closeTo(51000 / (40 * 52), 1e-6));
      expect(result.netRatio, closeTo(0.85, 1e-6));
      expect(result.deductionsRatio, closeTo(0.15, 1e-6));
    });

    test('converts hourly, daily, weekly, bi-weekly, and annual inputs', () {
      final hourly = SalaryEngine.calculate(
        baseAmount: 50,
        frequency: PayFrequency.hourly,
        hoursPerWeek: 40,
        daysPerWeek: 5,
        taxPercent: 20,
      );
      expect(hourly.grossAnnual, closeTo(104000, 1e-6));
      expect(hourly.netAnnual, closeTo(83200, 1e-6));
      expect(hourly.netHourly, closeTo(40, 1e-6));

      final daily = SalaryEngine.calculate(
        baseAmount: 200,
        frequency: PayFrequency.daily,
        daysPerWeek: 5,
        taxPercent: 0,
      );
      expect(daily.grossAnnual, closeTo(52000, 1e-6));

      final weekly = SalaryEngine.calculate(
        baseAmount: 1000,
        frequency: PayFrequency.weekly,
        taxPercent: 10,
      );
      expect(weekly.grossAnnual, closeTo(52000, 1e-6));
      expect(weekly.netAnnual, closeTo(46800, 1e-6));

      final biWeekly = SalaryEngine.calculate(
        baseAmount: 2000,
        frequency: PayFrequency.biWeekly,
        taxPercent: 0,
      );
      expect(biWeekly.grossAnnual, closeTo(52000, 1e-6));

      final annual = SalaryEngine.calculate(
        baseAmount: 120000,
        frequency: PayFrequency.annual,
        taxPercent: 25,
      );
      expect(annual.netMonthly, closeTo(7500, 1e-6));
    });

    test('includes monthly bonus in gross and net calculations', () {
      final result = SalaryEngine.calculate(
        baseAmount: 60000,
        frequency: PayFrequency.annual,
        taxPercent: 10,
        monthlyBonus: 500,
      );

      expect(result.grossAnnual, closeTo(66000, 1e-6));
      expect(result.netAnnual, closeTo(59400, 1e-6));
      expect(result.netMonthly, closeTo(4950, 1e-6));
    });

    test('handles zero or negative edge cases safely without crashing', () {
      final result = SalaryEngine.calculate(
        baseAmount: -100,
        frequency: PayFrequency.monthly,
        hoursPerWeek: 0,
        daysPerWeek: 0,
        taxPercent: 80,
      );

      expect(result.grossAnnual, 0.0);
      expect(result.netAnnual, 0.0);
      expect(result.grossHourly, 0.0);
      expect(result.grossDaily, 0.0);
      expect(result.taxPercent, 50.0);
      expect(result.netRatio, 1.0);
    });

    test('formats clean clipboard summary text', () {
      final result = SalaryEngine.calculate(
        baseAmount: 5000,
        frequency: PayFrequency.monthly,
        taxPercent: 15,
      );
      final summary = result.toClipboardSummary();
      expect(summary, contains('PayCalc Salary Summary'));
      expect(summary, contains(r'$4,250.00'));
      expect(summary, contains(r'$51,000.00'));
    });
  });
}
