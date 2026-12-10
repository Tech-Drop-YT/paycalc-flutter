# PayCalc – Smart & Salary Calculator

**PayCalc** is a 100% offline, zero-permission Material 3 Flutter Android app for quick arithmetic, take-home salary conversions, and retail discount + sales tax calculations.

Package ID: `com.khandilshadsolutions.app.paycalc` · Publisher: Khan Dilshad Solutions

## Features

1. **Smart Calculator** – live answer preview, brackets, phone-style percentages (`200 + 10% = 220`), `+/-`, backspace, copy, division-by-zero handling, and a history of the last 30 calculations (tap to reuse).
2. **Salary & Take-Home Pay** – 6 pay frequencies, weekly hours and working days, 0–50% deductions, optional monthly bonus, net vs. deductions bar, full gross-to-net table and one-tap **Copy Summary**.
3. **Discount & Sales Tax** – quick discount chips, optional stacked extra discount, sales tax / VAT, final price, total saved and tax breakdown.
4. **Settings** – system / light / dark theme, currency symbol (display only), clear history, About & Privacy, open-source licenses.

## Privacy & compliance

- **No permissions:** the manifest declares no `<uses-permission>` (no `INTERNET`); the build script verifies this.
- **Offline:** no backend, accounts, ads or analytics.
- **Local only:** theme, currency symbol and the last 30 calculations are saved with `shared_preferences`; `allowBackup` is off.
- **Targets Android 16 (API 36)**, `minSdk 24`, AGP 9.1, Gradle 9.3.1, Kotlin 2.4, Java 17, R8 minify + resource shrinking.

## Project layout

```
lib/
  app_info.dart            name, version, publisher (keep in sync with pubspec)
  main.dart                app shell, tabs, settings wiring
  core/engines/            calculator, salary and discount maths (pure Dart)
  core/services/           SharedPreferences wrapper
  features/                calculator, salary, discount screens
  shared/widgets/          nav bar, cards, settings sheet, about dialog
test/                      engine unit tests and widget smoke tests
screenshots/               Play Store screenshot generator + PNGs
play_store/                listing, release guide, privacy policy, graphics
tool/                      icon generator, release build script, checks
```

## Develop

```bash
flutter pub get
flutter analyze
flutter test
flutter run
```

Regenerate assets when needed:

```bash
python tool/generate_icons.py && dart run flutter_launcher_icons   # icons + feature graphic
flutter test screenshots --update-goldens                          # store screenshots
python tool/check_listing.py                                       # listing character limits
```

## Release to Google Play

See **[play_store/RELEASE_GUIDE.md](play_store/RELEASE_GUIDE.md)** (signing key, `android/key.properties`, `bash tool/build_release.sh`, Play Console steps) and **[play_store/LISTING.md](play_store/LISTING.md)** (store texts, Data safety, content rating answers).

## CI

`.github/workflows/flutter_ci.yml` runs `flutter analyze`, `flutter test` and a release APK build on every push to `main`.
