# PayCalc – Release Guide

Package ID: `com.khandilshadsolutions.app.paycalc` · App label: **PayCalc** · Publisher: Khan Dilshad Solutions

## 1. Prepare the app for release

1. Bump the version if needed (see §6).
2. Run the checks from the project root:
   ```bash
   flutter analyze
   flutter test
   flutter test screenshots --update-goldens   # regenerates store screenshots
   python tool/check_listing.py                # Play character limits
   python tool/generate_icons.py && dart run flutter_launcher_icons   # only if branding changed
   ```
3. Review `play_store/LISTING.md` and host `play_store/privacy_policy.html` at a public URL.
4. Create your upload key and `android/key.properties` (§2–3) – without it the build is **debug-signed** and Play will reject it.
5. Build with `bash tool/build_release.sh` (§4).

## 2. Generate an upload signing key (once)

Keep the keystore and both passwords somewhere safe (password manager + offline backup). If you lose the upload key you must request an upload-key reset from Google.

```bash
keytool -genkeypair -v \
  -keystore /c/keys/paycalc-upload.jks \
  -storetype JKS -keyalg RSA -keysize 2048 -validity 10000 \
  -alias paycalc
```

Store the keystore **outside** the project (`*.jks` and `*.keystore` are git-ignored anyway).

## 3. `android/key.properties`

Create `android/key.properties` (git-ignored):

```properties
storePassword=<keystore password>
keyPassword=<key password>
keyAlias=paycalc
storeFile=C:/keys/paycalc-upload.jks
```

Use an **absolute** `storeFile` path: the build script builds from a copy of the project in another folder. `android/app/build.gradle.kts` reads this file automatically; if it is missing, the release build falls back to the debug key and prints a warning.

## 4. Build the release bundle

```bash
bash tool/build_release.sh
```

The script:
- copies the project to a folder without your username in its path (`/c/flutter-release/paycalc` on Windows Git Bash, `/Users/Shared/flutter-release/paycalc` on macOS, `/var/tmp/flutter-release/paycalc` on Linux; override with `PAYCALC_RELEASE_ROOT`),
- runs `flutter build appbundle --release` (R8 minification + resource shrinking),
- copies the result to `build/release/paycalc-release.aab`,
- fails if your login name appears inside the bundle, if the manifest requests `INTERNET`, or if the package ID is missing,
- prints the signer and warns if the bundle is debug-signed.

Equivalent manual command: `flutter build appbundle --release` (may embed your local paths).

## 5. Play Console submission

1. **Create app** → name *PayCalc: Salary & Calculator*, default language English (US), App, Free.
2. **Play App Signing** – keep it enabled (default). Google holds the app-signing key; you upload bundles signed with your *upload* key.
3. **Store listing** – copy texts from `LISTING.md`; upload the icon, feature graphic and the 6 screenshots.
4. **App content** – privacy policy URL, Ads = No, App access, Content rating (IARC), Target audience, Data safety (nothing collected or shared), Financial features declaration – answers are in `LISTING.md`.
5. **Store settings** – category *Finance* (or *Tools*), contact email.
6. **Testing → Closed testing** – create a track, add testers (email list or Google Group), upload `paycalc-release.aab`, paste the release notes, roll out.
7. **Production** – when eligible (see below), *Apply for production*, then create a production release with the same or a newer bundle.

### Closed testing requirement for new personal developer accounts

Personal developer accounts created after **13 November 2023** must run a **closed test with at least 12 testers who stay opted in for at least 14 consecutive days** before applying for production access. Organization accounts are exempt. Check the current numbers in Play Console → Dashboard, as Google may change them.

Tips: recruit more than 12 testers (some drop out), keep everyone opted in for the full 14 days, and ship at least one update from tester feedback during the test.

## 6. Updating the version

`pubspec.yaml`:

```yaml
version: 1.0.1+2   # <versionName>+<versionCode>
```

- `versionCode` (after `+`) must increase for every upload to Play.
- Also update `AppInfo.version` and `AppInfo.build` in `lib/app_info.dart` (shown in Settings and About; a unit test checks they match).
- Add release notes (max 500 characters) for each release.

## 7. Release checklist

- [ ] `flutter analyze` – no issues
- [ ] `flutter test` – all pass
- [ ] Screenshots regenerated and reviewed
- [ ] `android/key.properties` present → bundle release-signed
- [ ] `bash tool/build_release.sh` succeeds (no username, no INTERNET permission)
- [ ] Tested on at least one real phone (light + dark, small and large font size)
- [ ] Privacy policy URL live
- [ ] Version / versionCode bumped
