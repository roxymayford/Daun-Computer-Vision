/// Major version component (`x` in `x.<tens of build>.<ones of build>`).
const int appVersionMajor = 1;

/// Default build number when not overridden via `--dart-define=APP_BUILD_NUMBER=...`.
const int defaultAppBuildNumber = 12;

/// Build number injected at compile time (mirrors CI `github.run_number`).
const int appBuildNumber = int.fromEnvironment(
  'APP_BUILD_NUMBER',
  defaultValue: defaultAppBuildNumber,
);

const String _appVersionOverride = String.fromEnvironment('APP_VERSION');

/// Application version string (`DATA-MODEL.md` §5, `FR-24`).
///
/// Follows `<major>.<tens of build>.<ones of build>` (e.g. build 12 -> `1.1.2`).
/// Can be overridden at build time via `--dart-define=APP_VERSION=...` or
/// `--dart-define=APP_BUILD_NUMBER=...`.
const String appVersionName = _appVersionOverride != ''
    ? _appVersionOverride
    : '$appVersionMajor.${appBuildNumber ~/ 10}.${appBuildNumber % 10}';

/// Formats a semantic version from [buildNumber] using `<major>.<tens>.<ones>`.
String formatBuildVersion(int buildNumber, {int major = appVersionMajor}) {
  final int safeBuild = buildNumber < 0 ? 0 : buildNumber;
  return '$major.${safeBuild ~/ 10}.${safeBuild % 10}';
}
