import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/calculation_history_item.dart';

/// Offline-only persistence wrapper backed by [SharedPreferences].
class PreferencesService {
  PreferencesService(this._prefs);

  final SharedPreferences _prefs;

  static const String _themeModeKey = 'paycalc_theme_mode';
  static const String _historyKey = 'paycalc_calc_history';
  static const String _currencyKey = 'paycalc_currency_symbol';
  static const int maxHistoryItems = 30;

  static Future<PreferencesService> create() async {
    final prefs = await SharedPreferences.getInstance();
    return PreferencesService(prefs);
  }

  ThemeMode getThemeMode() {
    final saved = _prefs.getString(_themeModeKey);
    return switch (saved) {
      'light' => ThemeMode.light,
      'system' => ThemeMode.system,
      _ => ThemeMode.dark,
    };
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    final value = switch (mode) {
      ThemeMode.light => 'light',
      ThemeMode.system => 'system',
      ThemeMode.dark => 'dark',
    };
    await _prefs.setString(_themeModeKey, value);
  }

  String getCurrencySymbol() => _prefs.getString(_currencyKey) ?? r'$';

  Future<void> setCurrencySymbol(String symbol) async {
    await _prefs.setString(_currencyKey, symbol);
  }

  List<CalculationHistoryItem> getHistory() {
    final raw = _prefs.getString(_historyKey) ?? '';
    return CalculationHistoryItem.decodeList(raw);
  }

  Future<List<CalculationHistoryItem>> addHistoryItem(
    CalculationHistoryItem item,
  ) async {
    final current = getHistory().toList();
    // Avoid duplicating identical consecutive entry at the top.
    if (current.isNotEmpty &&
        current.first.expression == item.expression &&
        current.first.result == item.result) {
      return current;
    }

    current.insert(0, item);
    if (current.length > maxHistoryItems) {
      current.removeRange(maxHistoryItems, current.length);
    }
    await _prefs.setString(
      _historyKey,
      CalculationHistoryItem.encodeList(current),
    );
    return current;
  }

  Future<void> clearHistory() async {
    await _prefs.remove(_historyKey);
  }
}
