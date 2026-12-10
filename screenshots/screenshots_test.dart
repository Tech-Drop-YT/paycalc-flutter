// Renders the six 1080×1920 Play Store screenshots from the real app.
//
//   flutter test screenshots --update-goldens
//
// Fonts: Roboto and MaterialIcons are loaded from the Flutter SDK cache
// first, otherwise text renders as boxes.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paycalc/core/models/calculation_history_item.dart';
import 'package:paycalc/core/services/preferences_service.dart';
import 'package:paycalc/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _physical = Size(1080, 1920);
const _dpr = 2.0; // 540 × 960 logical canvas
const _phone = Size(412, 868);

Directory _sdkMaterialFonts() {
  final candidates = <String>[
    if (Platform.environment['FLUTTER_ROOT'] != null)
      '${Platform.environment['FLUTTER_ROOT']}/bin/cache',
  ];
  var dir = File(Platform.resolvedExecutable).parent;
  for (var i = 0; i < 7; i++) {
    candidates.add(dir.path);
    dir = dir.parent;
  }
  for (final c in candidates) {
    for (final rel in [
      'artifacts/material_fonts',
      'bin/cache/artifacts/material_fonts',
      'material_fonts',
    ]) {
      final d = Directory('$c/$rel');
      if (File('${d.path}/materialicons-regular.otf').existsSync()) return d;
    }
  }
  throw StateError('Could not find the Flutter SDK material_fonts folder');
}

Future<void> _load(String family, List<String> paths) async {
  final loader = FontLoader(family);
  for (final p in paths) {
    loader
        .addFont(Future.value(ByteData.sublistView(File(p).readAsBytesSync())));
  }
  await loader.load();
}

Future<void> _loadRealFonts() async {
  final d = _sdkMaterialFonts().path;
  await _load('Roboto', [
    for (final w in ['light', 'regular', 'medium', 'bold', 'black'])
      '$d/roboto-$w.ttf',
  ]);
  await _load('MaterialIcons', ['$d/materialicons-regular.otf']);
}

class Shot {
  const Shot(
    this.file,
    this.line1,
    this.line2,
    this.top,
    this.bottom, {
    this.lightApp = false,
  });
  final String file;
  final bool lightApp;
  final String line1;
  final String line2;
  final Color top;
  final Color bottom;
}

/// Gradient backdrop, bold two-line headline and the app in a phone frame.
class ShotFrame extends StatelessWidget {
  const ShotFrame({super.key, required this.shot, required this.app});
  final Shot shot;
  final Widget app;

  @override
  Widget build(BuildContext context) {
    const headline = TextStyle(
      fontFamily: 'Roboto',
      fontSize: 38,
      height: 1.1,
      fontWeight: FontWeight.w700,
      color: Colors.white,
    );
    return Directionality(
      textDirection: TextDirection.ltr,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [shot.top, shot.bottom],
          ),
        ),
        child: Column(
          children: [
            const SizedBox(height: 46),
            Text(shot.line1, textAlign: TextAlign.center, style: headline),
            const SizedBox(height: 4),
            Text(
              shot.line2,
              textAlign: TextAlign.center,
              style: headline.copyWith(color: const Color(0xFFA7F3D0)),
            ),
            const SizedBox(height: 30),
            Expanded(
              child: Align(
                alignment: Alignment.topCenter,
                child: AspectRatio(
                  aspectRatio: _phone.width / _phone.height,
                  child: Container(
                    padding: const EdgeInsets.all(7),
                    decoration: BoxDecoration(
                      color: const Color(0xFF05070D),
                      borderRadius: BorderRadius.circular(46),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x66000000),
                          blurRadius: 40,
                          offset: Offset(0, 16),
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(39),
                      child: FittedBox(
                        child: SizedBox.fromSize(
                          size: _phone,
                          child: MediaQuery(
                            data: const MediaQueryData(
                              size: _phone,
                              devicePixelRatio: 2.625,
                              padding: EdgeInsets.only(top: 30, bottom: 12),
                              viewPadding: EdgeInsets.only(top: 30, bottom: 12),
                            ),
                            child: Stack(
                              children: [
                                Positioned.fill(child: app),
                                Positioned(
                                  top: 0,
                                  left: 0,
                                  right: 0,
                                  height: 30,
                                  child: _StatusBar(light: shot.lightApp),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 34),
          ],
        ),
      ),
    );
  }
}

class _StatusBar extends StatelessWidget {
  const _StatusBar({required this.light});

  final bool light;

  @override
  Widget build(BuildContext context) {
    final color = light ? const Color(0xFF0F172A) : Colors.white;
    final style = TextStyle(
      fontFamily: 'Roboto',
      fontSize: 14,
      fontWeight: FontWeight.w500,
      color: color,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 22),
      child: Row(
        children: [
          Text('9:41', style: style),
          const Spacer(),
          Icon(Icons.signal_cellular_alt_rounded, size: 15, color: color),
          const SizedBox(width: 4),
          Icon(Icons.wifi_rounded, size: 15, color: color),
          const SizedBox(width: 4),
          Icon(Icons.battery_full_rounded, size: 15, color: color),
        ],
      ),
    );
  }
}

Future<PreferencesService> _prefs({
  String theme = 'dark',
  String currency = r'$',
  bool history = false,
}) async {
  final values = <String, Object>{
    'paycalc_theme_mode': theme,
    'paycalc_currency_symbol': currency,
  };
  if (history) {
    final t = DateTime(2026, 12, 10, 18, 30).millisecondsSinceEpoch;
    const entries = [
      ('2450×12+8%', '31,752'),
      ('86.40÷3', '28.8'),
      ('1250-15%', '1,062.5'),
      ('(18.5+21.25)÷2', '19.875'),
      ('4500×20%', '900'),
      ('0.1+0.2', '0.3'),
    ];
    values['paycalc_calc_history'] = CalculationHistoryItem.encodeList([
      for (var i = 0; i < entries.length; i++)
        CalculationHistoryItem(
          expression: entries[i].$1,
          result: entries[i].$2,
          timestampMs: t - i * 37 * 60 * 1000,
        ),
    ]);
  }
  // ignore: invalid_use_of_visible_for_testing_member
  SharedPreferences.setMockInitialValues(values);
  return PreferencesService.create();
}

Future<void> _render(
  WidgetTester tester,
  Shot shot,
  PreferencesService prefs, {
  int tab = 0,
  Future<void> Function()? then,
}) async {
  tester.view.physicalSize = _physical;
  tester.view.devicePixelRatio = _dpr;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ShotFrame(
      shot: shot,
      app: PayCalcApp(preferencesService: prefs, initialTab: tab),
    ),
  );
  await tester.pumpAndSettle();
  if (then != null) {
    await then();
    await tester.pumpAndSettle();
  }
  await expectLater(
    find.byType(ShotFrame),
    matchesGoldenFile('${shot.file}.png'),
  );
}

Future<void> _keys(WidgetTester tester, List<String> keys) async {
  for (final k in keys) {
    await tester.tap(find.text(k).last);
    await tester.pump();
  }
}

void main() {
  setUpAll(_loadRealFonts);

  testWidgets('01 calculator', (tester) async {
    final prefs = (await tester.runAsync(() => _prefs()))!;
    await _render(
      tester,
      const Shot(
        '01_calculator',
        'Answers as',
        'you type',
        Color(0xFF064E3B),
        Color(0xFF0F172A),
      ),
      prefs,
      then: () => _keys(
        tester,
        ['2', '4', '5', '0', '×', '1', '2', '+', '8', '%'],
      ),
    );
  });

  testWidgets('02 salary', (tester) async {
    final prefs = (await tester.runAsync(() => _prefs()))!;
    await _render(
      tester,
      const Shot(
        '02_salary',
        'Know your',
        'take-home pay',
        Color(0xFF047857),
        Color(0xFF0F172A),
      ),
      prefs,
      tab: 1,
    );
  });

  testWidgets('03 salary table', (tester) async {
    final prefs = (await tester.runAsync(() => _prefs()))!;
    await _render(
      tester,
      const Shot(
        '03_salary_table',
        'Hourly to yearly',
        'in one view',
        Color(0xFF0E7490),
        Color(0xFF0F172A),
      ),
      prefs,
      tab: 1,
      then: () async {
        await tester.scrollUntilVisible(
          find.text('Copy Summary'),
          300,
          scrollable: find.byType(Scrollable).at(1),
        );
      },
    );
  });

  testWidgets('04 discount', (tester) async {
    final prefs = (await tester.runAsync(() => _prefs()))!;
    await _render(
      tester,
      const Shot(
        '04_discount',
        'Discounts & tax',
        'worked out instantly',
        Color(0xFFB45309),
        Color(0xFF0F172A),
      ),
      prefs,
      tab: 2,
    );
  });

  testWidgets('05 history', (tester) async {
    final prefs = (await tester.runAsync(() => _prefs(history: true)))!;
    await _render(
      tester,
      const Shot(
        '05_history',
        'Your history,',
        'only on your phone',
        Color(0xFF4338CA),
        Color(0xFF0F172A),
      ),
      prefs,
      then: () => tester.tap(find.byTooltip('Calculation History')),
    );
  });

  testWidgets('06 light theme and currency', (tester) async {
    final prefs =
        (await tester.runAsync(() => _prefs(theme: 'light', currency: '€')))!;
    await _render(
      tester,
      const Shot(
        '06_light_currency',
        'Your currency,',
        'light or dark',
        Color(0xFF10B981),
        Color(0xFF0E7490),
        lightApp: true,
      ),
      prefs,
      then: () => tester.tap(find.byTooltip('Settings')),
    );
  });
}
