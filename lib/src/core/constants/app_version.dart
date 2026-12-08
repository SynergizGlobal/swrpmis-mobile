/// Keep in sync with pubspec.yaml `version:` (name+build).
///
/// UI and update-check read this Dart constant so hot restart reflects bumps
/// without waiting on native PackageInfo / Generated.xcconfig rebuilds.
const String kAppVersion = '1.0.12+21';

/// Version name without build number (`1.0.12`).
String get kAppVersionName {
  final int plus = kAppVersion.indexOf('+');
  return plus < 0 ? kAppVersion : kAppVersion.substring(0, plus);
}

/// Build number (`21`).
String get kAppBuildNumber {
  final int plus = kAppVersion.indexOf('+');
  return plus < 0 ? '0' : kAppVersion.substring(plus + 1);
}

/// Compact label for login/footer: `v1.0.12(21)`.
String get kAppVersionCompactLabel => 'v$kAppVersionName($kAppBuildNumber)';

/// Profile/about style: `Version 1.0.12 (21)`.
String get kAppVersionDisplayLabel =>
    'Version $kAppVersionName ($kAppBuildNumber)';
