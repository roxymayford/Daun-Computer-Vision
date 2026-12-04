import 'dart:convert';

/// Runtime detection and UI threshold configuration loaded from app assets.
class AppConfig {
  /// Creates an [AppConfig] instance with all required settings.
  const AppConfig({
    required this.modelAsset,
    required this.modelVersion,
    required this.pluginConfThreshold,
    required this.tierConfidentMin,
    required this.tierUncertainMin,
    required this.liveMaxFps,
    required this.liveStabilizerWindowMs,
    required this.maxCandidates,
  });

  /// Asset path of the bundled LiteRT model.
  final String modelAsset;

  /// Semantic/date version string of the active model.
  final String modelVersion;

  /// Confidence threshold passed to the inference plugin.
  final double pluginConfThreshold;

  /// Minimum confidence score for the confident tier.
  final double tierConfidentMin;

  /// Minimum confidence score for the uncertain tier.
  final double tierUncertainMin;

  /// Maximum live detection callbacks processed per second.
  final int liveMaxFps;

  /// Sliding window duration in milliseconds for live label stabilization.
  final int liveStabilizerWindowMs;

  /// Maximum number of distinct candidate classes shown in uncertain state.
  final int maxCandidates;

  /// Parses and validates an [AppConfig] from a raw JSON string.
  factory AppConfig.fromJsonString(String rawJson) {
    final dynamic decoded = jsonDecode(rawJson);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException(
        'app_config.json root must be a JSON object.',
      );
    }
    return AppConfig.fromJson(decoded);
  }

  /// Parses and validates an [AppConfig] from a JSON map.
  factory AppConfig.fromJson(Map<String, dynamic> json) {
    final config = AppConfig(
      modelAsset: _requireString(json, 'model_asset'),
      modelVersion: _requireString(json, 'model_version'),
      pluginConfThreshold: _requireDouble(json, 'plugin_conf_threshold'),
      tierConfidentMin: _requireDouble(json, 'tier_confident_min'),
      tierUncertainMin: _requireDouble(json, 'tier_uncertain_min'),
      liveMaxFps: _requireInt(json, 'live_max_fps'),
      liveStabilizerWindowMs: _requireInt(json, 'live_stabilizer_window_ms'),
      maxCandidates: _requireInt(json, 'max_candidates'),
    );
    config.validate();
    return config;
  }

  /// Validates configuration invariants (NFR-10, ADR-07, TC-23).
  void validate() {
    if (modelAsset.trim().isEmpty) {
      throw const FormatException('model_asset must not be empty.');
    }
    if (modelVersion.trim().isEmpty) {
      throw const FormatException('model_version must not be empty.');
    }
    if (!tierUncertainMin.isFinite ||
        tierUncertainMin <= 0.0 ||
        tierUncertainMin >= 1.0) {
      throw const FormatException(
        'tier_uncertain_min must be strictly between 0.0 and 1.0.',
      );
    }
    if (!tierConfidentMin.isFinite ||
        tierConfidentMin <= 0.0 ||
        tierConfidentMin > 1.0) {
      throw const FormatException('tier_confident_min must be in (0.0, 1.0].');
    }
    if (tierUncertainMin >= tierConfidentMin) {
      throw const FormatException(
        'tier_uncertain_min must be strictly less than tier_confident_min.',
      );
    }
    if (!pluginConfThreshold.isFinite ||
        (pluginConfThreshold - tierUncertainMin).abs() >= 1e-9) {
      throw const FormatException(
        'plugin_conf_threshold must equal tier_uncertain_min.',
      );
    }
    if (liveMaxFps <= 0) {
      throw const FormatException('live_max_fps must be greater than 0.');
    }
    if (liveStabilizerWindowMs <= 0) {
      throw const FormatException(
        'live_stabilizer_window_ms must be greater than 0.',
      );
    }
    if (maxCandidates <= 0) {
      throw const FormatException('max_candidates must be greater than 0.');
    }
  }

  static String _requireString(Map<String, dynamic> json, String key) {
    final Object? value = json[key];
    if (value is! String) {
      throw FormatException('Missing or non-string field: $key.');
    }
    return value;
  }

  static double _requireDouble(Map<String, dynamic> json, String key) {
    final Object? value = json[key];
    if (value is! num) {
      throw FormatException('Missing or non-numeric field: $key.');
    }
    return value.toDouble();
  }

  static int _requireInt(Map<String, dynamic> json, String key) {
    final Object? value = json[key];
    if (value is! int) {
      throw FormatException('Missing or non-integer field: $key.');
    }
    return value;
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is AppConfig &&
        other.modelAsset == modelAsset &&
        other.modelVersion == modelVersion &&
        other.pluginConfThreshold == pluginConfThreshold &&
        other.tierConfidentMin == tierConfidentMin &&
        other.tierUncertainMin == tierUncertainMin &&
        other.liveMaxFps == liveMaxFps &&
        other.liveStabilizerWindowMs == liveStabilizerWindowMs &&
        other.maxCandidates == maxCandidates;
  }

  @override
  int get hashCode => Object.hash(
    modelAsset,
    modelVersion,
    pluginConfThreshold,
    tierConfidentMin,
    tierUncertainMin,
    liveMaxFps,
    liveStabilizerWindowMs,
    maxCandidates,
  );

  @override
  String toString() {
    return 'AppConfig('
        'modelAsset: $modelAsset, '
        'modelVersion: $modelVersion, '
        'pluginConfThreshold: $pluginConfThreshold, '
        'tierConfidentMin: $tierConfidentMin, '
        'tierUncertainMin: $tierUncertainMin, '
        'liveMaxFps: $liveMaxFps, '
        'liveStabilizerWindowMs: $liveStabilizerWindowMs, '
        'maxCandidates: $maxCandidates'
        ')';
  }
}
