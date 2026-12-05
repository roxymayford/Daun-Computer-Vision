/// Application version string (`DATA-MODEL.md` §5, `FR-24`).
///
/// Mirrors `version:` prefix in `pubspec.yaml` and can be overridden at build
/// time via `--dart-define=APP_VERSION=...`.
const String appVersionName = String.fromEnvironment(
  'APP_VERSION',
  defaultValue: '1.0.0',
);
