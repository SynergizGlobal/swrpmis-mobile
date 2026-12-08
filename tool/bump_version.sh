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
