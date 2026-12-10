import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paycalc/app_info.dart';
import 'package:paycalc/core/services/preferences_service.dart';
import 'package:paycalc/core/utils/number_formatter.dart';
import 'package:paycalc/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<PreferencesService> _prefs(
    [Map<String, Object> values = const {}]) async {
  SharedPreferences.setMockInitialValues(values);
  return PreferencesService.create();
}

void main() {
  tearDown(() => NumberFormatter.currencySymbol = r'$');

  test('AppInfo version matches pubspec.yaml', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final match = RegExp(r'^version:\s*(\S+)\+(\d+)', multiLine: true)
        .firstMatch(pubspec)!;
    expect(AppInfo.version, match.group(1));
    expect(AppInfo.build, int.parse(match.group(2)!));
  });

  test('formatCurrency uses the selected symbol', () {
    expect(NumberFormatter.formatCurrency(1234.5), r'$1,234.50');
    NumberFormatter.currencySymbol = '€';
    expect(NumberFormatter.formatCurrency(-12), '-€12.00');
    NumberFormatter.currencySymbol = 'Rs';
    expect(NumberFormatter.formatCurrency(5000, decimalDigits: 0), 'Rs 5,000');
  });

  testWidgets('app starts, calculates and switches tabs', (tester) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(PayCalcApp(preferencesService: await _prefs()));
    await tester.pumpAndSettle();

    expect(find.text('Smart Calculator'), findsOneWidget);

    for (final key in ['2', '0', '0', '+', '1', '0', '%']) {
      await tester.tap(find.text(key).last);
      await tester.pump();
    }
    expect(find.text('= 220'), findsOneWidget);

    await tester.tap(find.text('Salary'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Take-Home'), findsWidgets);

    await tester.tap(find.text('Discount'));
    await tester.pumpAndSettle();
    expect(find.text('Original Price'), findsOneWidget);
  });

  testWidgets('settings sheet changes currency and persists it',
      (tester) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);

    final prefs = await _prefs();
    await tester.pumpWidget(PayCalcApp(preferencesService: prefs));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    expect(find.text('Currency symbol'), findsOneWidget);

    await tester.tap(find.widgetWithText(ChoiceChip, '€'));
    await tester.pumpAndSettle();
    expect(prefs.getCurrencySymbol(), '€');
    expect(NumberFormatter.currencySymbol, '€');
  });

  testWidgets('small phone with large text has no overflow', (tester) async {
    tester.view.physicalSize = const Size(720, 1280);
    tester.view.devicePixelRatio = 2.0;
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await tester.pumpWidget(PayCalcApp(preferencesService: await _prefs()));
    await tester.pumpAndSettle();
    for (final tab in ['Salary', 'Discount', 'Calc']) {
      await tester.tap(find.text(tab));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
