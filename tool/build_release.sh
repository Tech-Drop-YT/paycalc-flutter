#!/usr/bin/env bash
# Builds the PayCalc release Android App Bundle from a copy of the project in
# a folder whose path does not contain your login name. Flutter compiles the
# absolute project path into the app, so building in place could leak your
# username into the bundle. The script then checks the bundle for it.
#
# Usage:  bash tool/build_release.sh
# Env:    PAYCALC_RELEASE_ROOT   parent folder for the build copy
#                               (default: /Users/Shared/flutter-release on macOS,
#                                /c/flutter-release on Windows Git Bash,
#                                /var/tmp/flutter-release elsewhere)
#
# Output: build/release/paycalc-release.aab
set -euo pipefail

APP="paycalc"
PACKAGE_ID="com.khandilshadsolutions.app.paycalc"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"

fail() { echo "BUILD FAILED: $*" >&2; exit 1; }
step() { echo; echo "==> $*"; }

# ----------------------------------------------------------------- locations
if [[ -n "${PAYCALC_RELEASE_ROOT:-}" ]]; then
  RELEASE_ROOT="$PAYCALC_RELEASE_ROOT"
else
  case "$(uname -s)" in
    Darwin) RELEASE_ROOT="/Users/Shared/flutter-release" ;;
    MINGW* | MSYS* | CYGWIN*) RELEASE_ROOT="/c/flutter-release" ;;
    *) RELEASE_ROOT="/var/tmp/flutter-release" ;;
  esac
fi
BUILD_DIR="$RELEASE_ROOT/$APP"
OUT_DIR="$PROJECT_DIR/build/release"
OUT_AAB="$OUT_DIR/$APP-release.aab"

LOGIN_USER="${USER:-${USERNAME:-$(whoami)}}"
LOGIN_USER="${LOGIN_USER##*\\}" # strip DOMAIN\ on Windows
[[ -n "$LOGIN_USER" ]] || fail "could not determine the login name"

case "$BUILD_DIR" in
  *"$LOGIN_USER"*) fail "build folder '$BUILD_DIR' contains the login name; set PAYCALC_RELEASE_ROOT" ;;
esac
command -v flutter >/dev/null || fail "flutter is not on PATH"

# Gradle and pub caches normally live in the home folder and their absolute
# paths can be recorded in the bundle, so use caches outside it.
export GRADLE_USER_HOME="${PAYCALC_GRADLE_HOME:-$RELEASE_ROOT/gradle-home}"
export PUB_CACHE="${PAYCALC_PUB_CACHE:-$RELEASE_ROOT/pub-cache}"
for d in "$GRADLE_USER_HOME" "$PUB_CACHE"; do
  case "$d" in *"$LOGIN_USER"*) fail "cache folder '$d' contains the login name" ;; esac
  mkdir -p "$d"
done
echo "Build copy:       $BUILD_DIR"
echo "GRADLE_USER_HOME: $GRADLE_USER_HOME"
echo "PUB_CACHE:        $PUB_CACHE"

# ---------------------------------------------------------------- sync copy
step "Syncing the project to $BUILD_DIR"
mkdir -p "$BUILD_DIR" || fail "cannot create $BUILD_DIR"

EXCLUDES=(
  ".git" ".dart_tool" ".idea" ".vscode" "build" "coverage" "*.iml"
  ".flutter-plugins" ".flutter-plugins-dependencies"
  "android/.gradle" "android/.kotlin" "android/app/build" "android/build"
  "android/local.properties" "android/captures"
  "ios/Pods" "ios/.symlinks" "ios/Flutter/ephemeral" "ios/build"
  "screenshots/*.png" "screenshots/failures" "play_store"
)

if command -v rsync >/dev/null; then
  RSYNC_EX=()
  for e in "${EXCLUDES[@]}"; do RSYNC_EX+=("--exclude=$e"); done
  rsync -a --delete "${RSYNC_EX[@]}" "$PROJECT_DIR/" "$BUILD_DIR/" || fail "rsync failed"
else
  echo "rsync not found: using a tar copy (clean mirror)."
  find "$BUILD_DIR" -mindepth 1 -maxdepth 1 -exec rm -rf {} + 2>/dev/null || true
  TAR_EX=()
  for e in "${EXCLUDES[@]}"; do TAR_EX+=("--exclude=./$e"); done
  (cd "$PROJECT_DIR" && tar -cf - "${TAR_EX[@]}" .) | (cd "$BUILD_DIR" && tar -xf -) || fail "tar copy failed"
fi

# -------------------------------------------------------------------- build
cd "$BUILD_DIR"
step "flutter pub get"
flutter pub get || fail "flutter pub get failed"

step "flutter build appbundle --release"
flutter build appbundle --release || fail "flutter build appbundle failed"

SRC_AAB="$BUILD_DIR/build/app/outputs/bundle/release/app-release.aab"
[[ -f "$SRC_AAB" ]] || fail "bundle not found at $SRC_AAB"
mkdir -p "$OUT_DIR"
cp "$SRC_AAB" "$OUT_AAB" || fail "could not copy the bundle to $OUT_AAB"

# ------------------------------------------------------------- verification
step "Checking the bundle for the login name '$LOGIN_USER'"
# grep can crash on large binaries, so a Python scanner reads every zip
# member (UTF-8 and UTF-16) and fails safely if it cannot run.
PY=""
for cand in python3 python py; do
  # Skip stubs (e.g. the Windows Store alias) that exist but cannot run.
  if command -v "$cand" >/dev/null && "$cand" -c "import zipfile" >/dev/null 2>&1; then PY="$cand"; break; fi
done
[[ -n "$PY" ]] || fail "a working python is needed to scan the bundle"
SCAN_RC=0
"$PY" "$PROJECT_DIR/tool/scan_bundle.py" "$OUT_AAB" "$LOGIN_USER" || SCAN_RC=$?
if [[ $SCAN_RC -ne 0 ]]; then
  rm -f "$OUT_AAB"
  fail "login name found inside the bundle, or the scan failed (bundle deleted)"
fi

CHECK_DIR="$(mktemp -d)"
trap 'rm -rf "$CHECK_DIR"' EXIT
unzip -q -o "$OUT_AAB" base/manifest/AndroidManifest.xml -d "$CHECK_DIR" || fail "could not unzip the bundle"

step "Checking the manifest"
MANIFEST="$CHECK_DIR/base/manifest/AndroidManifest.xml"
PERMS="$(grep -a -o 'android.permission.[A-Z_]*' "$MANIFEST" | sort -u | tr '\n' ' ' || true)"
echo "Permission strings in manifest: ${PERMS:-<none>}"
echo "(android.permission.DUMP, if listed, guards AndroidX ProfileInstaller's receiver; it is not requested by the app.)"
if grep -a -q 'android.permission.INTERNET' "$MANIFEST"; then
  fail "the release manifest requests the INTERNET permission"
fi
grep -a -q "$PACKAGE_ID" "$MANIFEST" || fail "package id $PACKAGE_ID not found in the manifest"
echo "OK: no INTERNET permission, package id present."

step "Signature"
if command -v keytool >/dev/null; then
  CERT="$(keytool -printcert -jarfile "$OUT_AAB" 2>/dev/null | grep -m1 'Owner:' || true)"
  echo "Signer: ${CERT:-unknown}"
  if [[ "$CERT" == *"Android Debug"* ]]; then
    echo "WARNING: the bundle is DEBUG-SIGNED. Create android/key.properties"
    echo "         (see play_store/RELEASE_GUIDE.md) before uploading to Play."
  fi
fi

SIZE=$(wc -c <"$OUT_AAB" | tr -d ' ')
echo
echo "SUCCESS: $OUT_AAB ($((SIZE / 1024)) KB)"
