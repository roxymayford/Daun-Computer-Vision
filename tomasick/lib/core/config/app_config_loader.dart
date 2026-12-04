import 'package:flutter/services.dart';

import 'app_config.dart';

/// Loads and validates [AppConfig] from the Flutter asset bundle.
class AppConfigLoader {
  /// Creates a loader optionally backed by a custom [bundle] for testing.
  const AppConfigLoader({this.bundle});

  /// Default asset path for the bundled application configuration.
  static const String defaultAssetPath = 'assets/config/app_config.json';

  /// Optional asset bundle used instead of [rootBundle].
  final AssetBundle? bundle;

  /// Reads and validates [AppConfig] from [assetPath].
  Future<AppConfig> load({String assetPath = defaultAssetPath}) async {
    final String rawJson = await (bundle ?? rootBundle).loadString(assetPath);
    return AppConfig.fromJsonString(rawJson);
  }
}
