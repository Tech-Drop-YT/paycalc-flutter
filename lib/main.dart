import 'package:flutter/material.dart';

import 'core/models/calculation_history_item.dart';
import 'core/services/preferences_service.dart';
import 'core/theme/app_theme.dart';
import 'features/calculator/calculator_screen.dart';
import 'features/calculator/widgets/history_bottom_sheet.dart';
import 'features/discount/discount_screen.dart';
import 'features/salary/salary_screen.dart';
import 'shared/widgets/about_privacy_dialog.dart';
import 'shared/widgets/floating_pill_nav_bar.dart';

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
  });

  final PreferencesService preferencesService;

  @override
  State<PayCalcApp> createState() => _PayCalcAppState();
}

class _PayCalcAppState extends State<PayCalcApp> {
  late ThemeMode _themeMode;

  @override
  void initState() {
    super.initState();
    _themeMode = widget.preferencesService.getThemeMode();
  }

  Future<void> _toggleTheme() async {
    final nextMode =
        _themeMode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
    setState(() => _themeMode = nextMode);
    await widget.preferencesService.setThemeMode(nextMode);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'PayCalc',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: _themeMode,
      home: PayCalcHomeScreen(
        preferencesService: widget.preferencesService,
        themeMode: _themeMode,
        onToggleTheme: _toggleTheme,
      ),
    );
  }
}

/// Main 3-tab navigation shell with floating pill bar and top utilities.
class PayCalcHomeScreen extends StatefulWidget {
  const PayCalcHomeScreen({
    super.key,
    required this.preferencesService,
    required this.themeMode,
    required this.onToggleTheme,
  });

  final PreferencesService preferencesService;
  final ThemeMode themeMode;
  final VoidCallback onToggleTheme;

  @override
  State<PayCalcHomeScreen> createState() => _PayCalcHomeScreenState();
}

class _PayCalcHomeScreenState extends State<PayCalcHomeScreen> {
  int _selectedIndex = 0;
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
            Text(
              'PayCalc',
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
                letterSpacing: -0.3,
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
            onPressed: widget.onToggleTheme,
            icon: AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              child: Icon(
                isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
                key: ValueKey(isDark),
              ),
            ),
          ),
          IconButton(
            tooltip: 'About & Privacy',
            onPressed: () => AboutPrivacyDialog.show(context),
            icon: const Icon(Icons.info_outline_rounded),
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
              const SalaryScreen(),
              const DiscountScreen(),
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
