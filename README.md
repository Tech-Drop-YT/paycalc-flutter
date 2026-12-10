# PayCalc — Smart & Salary Calculator

**PayCalc** is a 100% offline, zero-permission Material 3 Flutter Android app designed for fast daily arithmetic, take-home salary conversions, and retail discount + tax calculations.

## Compliance & Privacy Highlights

- **Zero Android Permissions:** `android/app/src/main/AndroidManifest.xml` declares **no** `<uses-permission>` entries (`INTERNET`, `ACCESS_NETWORK_STATE`, `AD_ID`, `VIBRATE`, `CAMERA`, `STORAGE`, etc. are all omitted).
- **100% Offline:** No backend APIs, user accounts, login flows, ads, or analytics SDKs.
- **Target Android 16 (API 36):** Configured with `compileSdk = 36`, `targetSdk = 36`, `minSdk = 24`, Kotlin DSL (`build.gradle.kts`), AGP `8.7.3`, Gradle `8.10.2`, Java 17, and 16 KB page-size-compatible native packaging.
- **Local-Only Persistence:** Only theme preference and the last 30 calculator history entries are saved locally via `shared_preferences`.

## Features

1. **Smart Calculator**
   - Live real-time expression preview as you type.
   - Standard operations (`+`, `-`, `×`, `÷`, `%`, `()`, `.`, `AC`, `⌫`, `+/-`) powered by a pure-Dart recursive-descent parser.
   - Graceful division-by-zero and syntax error handling.
   - Local calculation history bottom sheet (up to 30 entries) with tap-to-reuse and Clear History.
2. **Salary & Take-Home Pay Calculator**
   - Base salary input with quick preset chips and 6 pay frequencies (`Hourly`, `Daily`, `Weekly`, `Bi-Weekly`, `Monthly`, `Annual`).
   - Configurable weekly working hours (default `40`), working days (default `5`), tax/deductions slider + direct input (`0%`–`50%`, default `15%`), and optional monthly bonus/allowance.
   - Live Bento summary cards, custom `CustomPaint` Net vs. Deductions ratio bar, full Gross vs. Net conversion table, and one-tap **Copy Summary**.
3. **Discount & Sales Tax Calculator**
   - Original price, quick discount chips (`10%`, `15%`, `20%`, `25%`, `50%`), optional stacked Additional Discount toggle, Sales Tax / VAT %, and live Final Price / Total Saved / Tax breakdown cards.

---

## Local Setup & Verification

### Prerequisites
- Flutter SDK (stable channel, Dart `>= 3.5.0`)
- Android Studio / Android SDK Platform 36 (`compileSdk = 36`)
- JDK 17

### 1. Clone and bootstrap Android wrapper (first time only)

```bash
git clone https://github.com/Tech-Drop-YT/paycalc-flutter.git
cd paycalc-flutter
```

Because this repository was generated without running `flutter create` locally, generate the Gradle wrapper scripts once (your custom `AndroidManifest.xml`, `build.gradle.kts`, and icons are preserved):

```bash
flutter create . --platforms=android
```

### 2. Verify code quality and tests

```bash
flutter pub get
flutter analyze
flutter test
```

### 3. Build and test a debug/release APK locally

```bash
flutter build apk --release
```

Output: `build/app/outputs/flutter-apk/app-release.apk`

---

## Preparing for Google Play Console Release

### 1. Update the Application ID (Important)

Before publishing to Google Play Console, replace the placeholder `com.paycalc.smartcalculator` with your own unique reverse-domain package name in:

1. `android/app/build.gradle.kts` (`namespace` and `defaultConfig.applicationId`)
2. `android/app/src/main/kotlin/com/paycalc/smartcalculator/MainActivity.kt` (`package ...` and folder path if you rename the Kotlin package)

### 2. Generate an Upload Keystore

Run `keytool` (included with JDK 17) to create a private `.jks` keystore outside the repository or in `android/app/`:

```bash
keytool -genkey -v -keystore android/app/upload-keystore.jks \
  -keyalg RSA -keysize 2048 -validity 10000 -alias upload
```

> **Never commit `*.jks`, `*.keystore`, or `android/key.properties`.** They are already listed in `.gitignore`.

### 3. Create `android/key.properties`

Create `android/key.properties` with your keystore credentials:

```properties
storePassword=<YOUR_STORE_PASSWORD>
keyPassword=<YOUR_KEY_PASSWORD>
keyAlias=upload
storeFile=upload-keystore.jks
```

*(Note: `storeFile` in `android/app/build.gradle.kts` resolves relative to `android/app/`, or you may provide an absolute path.)*

When `android/key.properties` is absent (such as on CI), `android/app/build.gradle.kts` automatically falls back to debug signing so `flutter build apk --release` still succeeds for testing.

### 4. Build the Signed App Bundle (`.aab`)

```bash
flutter build appbundle --release
```

Upload `build/app/outputs/bundle/release/app-release.aab` to **Google Play Console**.

---

## GitHub Actions CI

Every push to `main` runs `.github/workflows/flutter_ci.yml`:
1. Installs Java 17, Gradle 8.10.2, and Flutter (stable).
2. Runs `flutter pub get`, `flutter analyze`, `flutter test`, and `flutter build apk --release`.
3. Uploads `paycalc-release-apk` as a downloadable workflow artifact.
