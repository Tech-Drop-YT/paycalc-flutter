import 'package:flutter/material.dart';

import '../../app_info.dart';
import '../../core/utils/number_formatter.dart';
import 'about_privacy_dialog.dart';

/// Bottom sheet with appearance, currency, data and about options.
class SettingsSheet extends StatefulWidget {
  const SettingsSheet({
    super.key,
    required this.themeMode,
    required this.currencySymbol,
    required this.historyCount,
    required this.onThemeModeChanged,
    required this.onCurrencyChanged,
    required this.onClearHistory,
  });

  final ThemeMode themeMode;
  final String currencySymbol;
  final int historyCount;
  final ValueChanged<ThemeMode> onThemeModeChanged;
  final ValueChanged<String> onCurrencyChanged;
  final Future<void> Function() onClearHistory;

  static Future<void> show(
    BuildContext context, {
    required ThemeMode themeMode,
    required String currencySymbol,
    required int historyCount,
    required ValueChanged<ThemeMode> onThemeModeChanged,
    required ValueChanged<String> onCurrencyChanged,
    required Future<void> Function() onClearHistory,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: (_) => SettingsSheet(
        themeMode: themeMode,
        currencySymbol: currencySymbol,
        historyCount: historyCount,
        onThemeModeChanged: onThemeModeChanged,
        onCurrencyChanged: onCurrencyChanged,
        onClearHistory: onClearHistory,
      ),
    );
  }

  @override
  State<SettingsSheet> createState() => _SettingsSheetState();
}

class _SettingsSheetState extends State<SettingsSheet> {
  late ThemeMode _themeMode = widget.themeMode;
  late String _currency = widget.currencySymbol;
  late int _historyCount = widget.historyCount;

  Future<void> _confirmClearHistory() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear history?'),
        content: const Text(
          'All saved calculations on this device will be removed.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Clear'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await widget.onClearHistory();
    if (!mounted) return;
    setState(() => _historyCount = 0);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final sectionStyle = theme.textTheme.labelLarge?.copyWith(
      color: theme.colorScheme.primary,
      fontWeight: FontWeight.w700,
    );

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Settings',
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 20),
          Text('Appearance', style: sectionStyle),
          const SizedBox(height: 10),
          SegmentedButton<ThemeMode>(
            segments: const [
              ButtonSegment(
                value: ThemeMode.system,
                label: Text('System'),
                icon: Icon(Icons.brightness_auto_rounded),
              ),
              ButtonSegment(
                value: ThemeMode.light,
                label: Text('Light'),
                icon: Icon(Icons.light_mode_rounded),
              ),
              ButtonSegment(
                value: ThemeMode.dark,
                label: Text('Dark'),
                icon: Icon(Icons.dark_mode_rounded),
              ),
            ],
            selected: {_themeMode},
            showSelectedIcon: false,
            onSelectionChanged: (selection) {
              final mode = selection.first;
              setState(() => _themeMode = mode);
              widget.onThemeModeChanged(mode);
            },
          ),
          const SizedBox(height: 24),
          Text('Currency symbol', style: sectionStyle),
          const SizedBox(height: 4),
          Text(
            'Used for salary and price amounts. Display only – no '
            'exchange rates are applied.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final symbol in NumberFormatter.currencySymbols)
                ChoiceChip(
                  label: Text(symbol),
                  selected: symbol == _currency,
                  onSelected: (_) {
                    setState(() => _currency = symbol);
                    widget.onCurrencyChanged(symbol);
                  },
                ),
            ],
          ),
          const SizedBox(height: 24),
          Text('Data', style: sectionStyle),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.delete_sweep_rounded),
            title: const Text('Clear calculation history'),
            subtitle: Text(
              _historyCount == 0
                  ? 'No saved calculations'
                  : '$_historyCount saved on this device',
            ),
            enabled: _historyCount > 0,
            onTap: _confirmClearHistory,
          ),
          const SizedBox(height: 8),
          Text('About', style: sectionStyle),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.verified_user_rounded),
            title: const Text('About & Privacy'),
            subtitle: const Text('100% offline • no data collected'),
            onTap: () => AboutPrivacyDialog.show(context),
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.description_outlined),
            title: const Text('Open-source licenses'),
            onTap: () => showLicensePage(
              context: context,
              applicationName: AppInfo.name,
              applicationVersion: 'v${AppInfo.version}',
              applicationLegalese: '© 2026 ${AppInfo.publisher}',
            ),
          ),
          const SizedBox(height: 8),
          Center(
            child: Text(
              '${AppInfo.name} v${AppInfo.version} (${AppInfo.build}) • '
              '${AppInfo.publisher}',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
