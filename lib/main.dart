import 'package:flutter/material.dart';

import 'app_info.dart';
import 'core/models/calculation_history_item.dart';
import 'core/services/preferences_service.dart';
import 'core/theme/app_theme.dart';
import 'core/utils/number_formatter.dart';
import 'features/calculator/calculator_screen.dart';
import 'features/calculator/widgets/history_bottom_sheet.dart';
import 'features/discount/discount_screen.dart';
import 'features/salary/salary_screen.dart';
import 'shared/widgets/floating_pill_nav_bar.dart';
import 'shared/widgets/settings_sheet.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final preferencesService = await PreferencesService.create();
  runApp(PayCalcApp(preferencesService: preferencesService));
}

/// Root widget for PayCalc (100% offline Smart & Salary Calculator).
class PayCalcApp extends StatefulWidget {
  const PayCalcApp({
    super.key,
    required this.preferencesService,
    this.initialTab = 0,
  });

  final PreferencesService preferencesService;

  /// Tab shown first (0 Calc, 1 Salary, 2 Discount).
  final int initialTab;

  @override
  State<PayCalcApp> createState() => _PayCalcAppState();
}

class _PayCalcAppState extends State<PayCalcApp> {
  late ThemeMode _themeMode;
  late String _currencySymbol;

  @override
  void initState() {
    super.initState();
    _themeMode = widget.preferencesService.getThemeMode();
    _currencySymbol = widget.preferencesService.getCurrencySymbol();
    NumberFormatter.currencySymbol = _currencySymbol;
  }

  Future<void> _setThemeMode(ThemeMode mode) async {
    setState(() => _themeMode = mode);
    await widget.preferencesService.setThemeMode(mode);
  }

  Future<void> _setCurrency(String symbol) async {
    NumberFormatter.currencySymbol = symbol;
    setState(() => _currencySymbol = symbol);
    await widget.preferencesService.setCurrencySymbol(symbol);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppInfo.name,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: _themeMode,
      home: PayCalcHomeScreen(
        preferencesService: widget.preferencesService,
        initialTab: widget.initialTab,
        themeMode: _themeMode,
        currencySymbol: _currencySymbol,
        onThemeModeChanged: _setThemeMode,
        onCurrencyChanged: _setCurrency,
      ),
    );
  }
}

/// Main 3-tab navigation shell with floating pill bar and top utilities.
class PayCalcHomeScreen extends StatefulWidget {
  const PayCalcHomeScreen({
    super.key,
    required this.preferencesService,
    this.initialTab = 0,
    required this.themeMode,
    required this.currencySymbol,
    required this.onThemeModeChanged,
    required this.onCurrencyChanged,
  });

  final PreferencesService preferencesService;
  final int initialTab;
  final ThemeMode themeMode;
  final String currencySymbol;
  final ValueChanged<ThemeMode> onThemeModeChanged;
  final ValueChanged<String> onCurrencyChanged;

  @override
  State<PayCalcHomeScreen> createState() => _PayCalcHomeScreenState();
}

class _PayCalcHomeScreenState extends State<PayCalcHomeScreen> {
  late int _selectedIndex = widget.initialTab.clamp(0, 2);
  late List<CalculationHistoryItem> _history;
  CalculationHistoryItem? _selectedHistoryItem;

  static const List<NavDestination> _destinations = [
    NavDestination(
      label: 'Calc',
      icon: Icons.calculate_outlined,
      activeIcon: Icons.calculate_rounded,
    ),
    NavDestination(
      label: 'Salary',
      icon: Icons.payments_outlined,
      activeIcon: Icons.payments_rounded,
    ),
    NavDestination(
      label: 'Discount',
      icon: Icons.local_offer_outlined,
      activeIcon: Icons.local_offer_rounded,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _history = widget.preferencesService.getHistory();
  }

  Future<void> _saveCalculation(CalculationHistoryItem item) async {
    final updated = await widget.preferencesService.addHistoryItem(item);
    if (!mounted) return;
    setState(() => _history = updated);
  }

  Future<void> _clearHistory() async {
    await widget.preferencesService.clearHistory();
    if (!mounted) return;
    setState(() => _history = const []);
  }

  void _openHistorySheet() {
    HistoryBottomSheet.show(
      context,
      items: _history,
      onSelect: (item) {
        setState(() {
          _selectedIndex = 0;
          _selectedHistoryItem = item;
        });
      },
      onClear: _clearHistory,
    );
  }

  void _toggleTheme(bool isDark) {
    widget.onThemeModeChanged(isDark ? ThemeMode.light : ThemeMode.dark);
  }

  void _openSettings() {
    SettingsSheet.show(
      context,
      themeMode: widget.themeMode,
      currencySymbol: widget.currencySymbol,
      historyCount: _history.length,
      onThemeModeChanged: widget.onThemeModeChanged,
      onCurrencyChanged: widget.onCurrencyChanged,
      onClearHistory: _clearHistory,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final keyboardVisible = MediaQuery.viewInsetsOf(context).bottom > 80;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 16,
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: AppTheme.emeraldAccent.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                Icons.calculate_rounded,
                size: 20,
                color: theme.colorScheme.primary,
              ),
            ),
            const SizedBox(width: 10),
            Flexible(
              child: Text(
                AppInfo.name,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.3,
                ),
              ),
            ),
          ],
        ),
        actions: [
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 180),
            child: _selectedIndex == 0
                ? IconButton(
                    key: const ValueKey('history-btn'),
                    tooltip: 'Calculation History',
                    onPressed: _openHistorySheet,
                    icon: const Icon(Icons.history_rounded),
                  )
                : const SizedBox.shrink(key: ValueKey('no-history-btn')),
          ),
          IconButton(
            tooltip: isDark ? 'Switch to Light Mode' : 'Switch to Dark Mode',
            onPressed: () => _toggleTheme(isDark),
            icon: AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              child: Icon(
                isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
                key: ValueKey(isDark),
              ),
            ),
          ),
          IconButton(
            tooltip: 'Settings',
            onPressed: _openSettings,
            icon: const Icon(Icons.settings_outlined),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: Stack(
        children: [
          IndexedStack(
            index: _selectedIndex,
            children: [
              CalculatorScreen(
                onSaveCalculation: _saveCalculation,
                selectedHistoryItem: _selectedHistoryItem,
                onHistoryItemConsumed: () {
                  setState(() => _selectedHistoryItem = null);
                },
              ),
              SalaryScreen(currencySymbol: widget.currencySymbol),
              DiscountScreen(currencySymbol: widget.currencySymbol),
            ],
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: SafeArea(
              top: false,
              child: IgnorePointer(
                ignoring: keyboardVisible,
                child: AnimatedOpacity(
                  opacity: keyboardVisible ? 0.0 : 1.0,
                  duration: const Duration(milliseconds: 160),
                  child: FloatingPillNavBar(
                    selectedIndex: _selectedIndex,
                    destinations: _destinations,
                    onSelected: (index) {
                      FocusScope.of(context).unfocus();
                      setState(() => _selectedIndex = index);
                    },
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
