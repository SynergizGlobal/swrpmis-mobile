/// Whether the app should read Remote Config and prompt for in-app updates.
///
/// Only production release builds are checked; QA and non-release builds skip
/// the update flow entirely.
bool shouldCheckForAppUpdate({
  required bool isQa,
  required bool isReleaseMode,
}) {
  return !isQa && isReleaseMode;
}