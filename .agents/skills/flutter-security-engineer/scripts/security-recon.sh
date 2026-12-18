#!/usr/bin/env bash
# Read-only reconnaissance helper. Run from the repository root or pass a path.
set -u

REPO_ROOT="${1:-.}"
if [ ! -d "$REPO_ROOT" ]; then
  echo "Repository path not found: $REPO_ROOT" >&2
  exit 2
fi
cd "$REPO_ROOT" || exit 2

echo "== Key project, platform & CI configuration =="
find . -type f \( \
  -name 'pubspec.yaml' -o -name 'pubspec.lock' -o -name 'analysis_options.yaml' \
  -o -name 'AndroidManifest.xml' -o -name 'build.gradle' -o -name 'build.gradle.kts' \
  -o -name 'network_security_config*.xml' -o -name 'proguard-rules.pro' \
  -o -name 'Info.plist' -o -name '*.entitlements' \
  -o -name 'firebase.json' -o -name 'firestore.rules' -o -name 'storage.rules' \
  -o -path './web/index.html' -o -path './.github/workflows/*.yml' -o -path './.github/workflows/*.yaml' \
\) -not -path '*/.git/*' -not -path '*/.dart_tool/*' -not -path '*/build/*' -not -path '*/ios/Pods/*' -not -path '*/.widget_preview/*' -print 2>/dev/null | sort

echo
echo "== Potential secret or signing files (names only) =="
find . -type f \( \
  -name '.env' -o -name '.env.*' -o -name '*.pem' -o -name '*.p12' -o -name '*.key' \
  -o -name '*.jks' -o -name '*.keystore' -o -name '*service-account*.json' \
  -o -name 'google-services.json' -o -name 'GoogleService-Info.plist' \
\) -not -path '*/.git/*' -not -path '*/.dart_tool/*' -not -path '*/build/*' -print 2>/dev/null | sort

echo
echo "== High-signal Dart source references =="
PATTERN="MethodChannel|EventChannel|app_links|getInitialLink|uriLinkStream|GoRoute|onGenerateRoute|badCertificateCallback|HttpOverrides|SecurityContext|http://|LogInterceptor|SharedPreferences|FlutterSecureStorage|Hive\.openBox|openDatabase|customSelect|customStatement|rawQuery|Encrypter|AES|IV\.|Random\(|md5|sha1|loadRequest|loadHtmlString|JavaScriptMode|addJavaScriptChannel|evaluateJavascript|launchUrl|OpenFile|FilePicker|postMessage|js_interop|MarionetteBinding|BEGIN PRIVATE KEY"
SEARCH_DIRS=()
[ -d "lib" ] && SEARCH_DIRS+=("lib")
[ -d "packages" ] && SEARCH_DIRS+=("packages")

if [ "${#SEARCH_DIRS[@]}" -eq 0 ]; then
  echo "No lib/ or packages/ directory found."
elif command -v rg >/dev/null 2>&1; then
  rg -n --no-heading "$PATTERN" "${SEARCH_DIRS[@]}" 2>/dev/null || true
elif command -v grep >/dev/null 2>&1; then
  grep -rnE --include='*.dart' --exclude='*.g.dart' --exclude='*.freezed.dart' "$PATTERN" "${SEARCH_DIRS[@]}" 2>/dev/null || true
else
  echo "Neither rg nor grep is installed; skipping source search."
fi

echo
echo "Search hits are leads, not confirmed vulnerabilities."
