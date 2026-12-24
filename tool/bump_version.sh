#!/usr/bin/env bash
# Bump pubspec.yaml and lib/src/core/constants/app_version.dart together.
# Usage: tool/bump_version.sh 1.0.13+22
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
VERSION="${1:-}"

if [[ ! "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+\+[0-9]+$ ]]; then
  echo "Usage: $0 <version+build>   e.g. 1.0.13+22" >&2
  exit 1
fi

PUBSPEC="$ROOT/pubspec.yaml"
APP_VERSION="$ROOT/lib/src/core/constants/app_version.dart"

if [[ ! -f "$PUBSPEC" || ! -f "$APP_VERSION" ]]; then
  echo "Missing pubspec.yaml or app_version.dart" >&2
  exit 1
fi

perl -i -pe "s/^version:\\s*.*/version: $VERSION/" "$PUBSPEC"
perl -i -pe "s/^const String kAppVersion = '.*?';/const String kAppVersion = '$VERSION';/" "$APP_VERSION"

echo "Synced version to $VERSION"
echo "  - pubspec.yaml"
echo "  - lib/src/core/constants/app_version.dart"
echo
echo "Next: regenerate native metadata on BOTH platforms before release uploads."
echo "  # Android — refresh local.properties, then ship AAB"
echo "  flutter build apk --config-only"
echo "  flutter build appbundle"
echo
echo "  # iOS — refresh Generated.xcconfig, then ship IPA"
echo "  flutter build ipa --config-only   # or: flutter build ipa"
echo
echo "Do NOT ship from Android Studio / Xcode alone after a bump — they may keep"
echo "stale flutter.versionCode / FLUTTER_BUILD_NAME while the other platform is correct."
