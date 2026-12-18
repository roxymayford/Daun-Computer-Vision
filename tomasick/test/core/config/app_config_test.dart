import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tomasick/core/config/app_config.dart';
import 'package:tomasick/core/config/app_config_loader.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Map<String, dynamic> validJson({
    Object? modelAsset = 'assets/models/best.tflite',
    Object? modelVersion = 'yolo26n-E3_n_640-e2e-w8a32-2026-12-04',
    Object? pluginConfThreshold = 0.35,
    Object? tierConfidentMin = 0.65,
    Object? tierUncertainMin = 0.35,
    Object? liveMaxFps = 10,
    Object? liveStabilizerWindowMs = 1000,
    Object? maxCandidates = 2,
  }) {
    return <String, dynamic>{
      'model_asset': modelAsset,
      'model_version': modelVersion,
      'plugin_conf_threshold': pluginConfThreshold,
      'tier_confident_min': tierConfidentMin,
      'tier_uncertain_min': tierUncertainMin,
      'live_max_fps': liveMaxFps,
      'live_stabilizer_window_ms': liveStabilizerWindowMs,
      'max_candidates': maxCandidates,
    };
  }

  // TC-23 / NFR-10 / ADR-07 / ML-INTEGRATION §5-6
  group('TC-23 AppConfig & bundled assets', () {
    test(
      'loads and validates bundled app_config.json via AppConfigLoader',
      () async {
        const loader = AppConfigLoader();
        final AppConfig config = await loader.load();

        expect(config.modelAsset, 'assets/models/best.tflite');
        expect(
          config.modelVersion,
          'yolo26n-E4_merged_640-ep100-e2e-w8a32-2026-12-18',
        );
        expect(config.pluginConfThreshold, 0.35);
        expect(config.tierConfidentMin, 0.65);
        expect(config.tierUncertainMin, 0.35);
        expect(config.liveMaxFps, 10);
        expect(config.liveStabilizerWindowMs, 1000);
        expect(config.maxCandidates, 2);
        expect(config.tierUncertainMin, lessThan(config.tierConfidentMin));
        expect(config.pluginConfThreshold, config.tierUncertainMin);
      },
    );

    test(
      'bundled best.tflite and labels.txt match ML-INTEGRATION contract',
      () async {
        final AppConfig config = await const AppConfigLoader().load();

        final ByteData modelData = await rootBundle.load(config.modelAsset);
        expect(modelData.lengthInBytes, 2822037);

        final String rawLabels = await rootBundle.loadString(
          'assets/models/labels.txt',
        );
        final List<String> labels = rawLabels
            .split('\n')
            .map((line) => line.trim())
            .where((line) => line.isNotEmpty)
            .toList();

        expect(labels, <String>[
          'bacterial_spot',
          'early_blight',
          'healthy',
          'late_blight',
          'leaf_mold',
          'mosaic_virus',
          'septoria_spot',
          'spotted_spider_mites',
          'target_spot',
          'yellow_leaf_curl',
        ]);
      },
    );

    test(
      'throws FormatException when tier_uncertain_min >= tier_confident_min',
      () {
        expect(
          () => AppConfig.fromJson(
            validJson(
              pluginConfThreshold: 0.65,
              tierUncertainMin: 0.65,
              tierConfidentMin: 0.65,
            ),
          ),
          throwsFormatException,
        );

        expect(
          () => AppConfig.fromJson(
            validJson(
              pluginConfThreshold: 0.70,
              tierUncertainMin: 0.70,
              tierConfidentMin: 0.65,
            ),
          ),
          throwsFormatException,
        );
      },
    );

    test(
      'throws FormatException when plugin_conf_threshold != tier_uncertain_min',
      () {
        expect(
          () => AppConfig.fromJson(
            validJson(pluginConfThreshold: 0.40, tierUncertainMin: 0.35),
          ),
          throwsFormatException,
        );
      },
    );

    test('throws FormatException when thresholds are out of bounds', () {
      for (final double invalidUncertain in <double>[0.0, -0.1, 1.0, 1.2]) {
        expect(
          () => AppConfig.fromJson(
            validJson(
              pluginConfThreshold: invalidUncertain,
              tierUncertainMin: invalidUncertain,
            ),
          ),
          throwsFormatException,
        );
      }

      for (final double invalidConfident in <double>[0.0, -0.5, 1.01]) {
        expect(
          () =>
              AppConfig.fromJson(validJson(tierConfidentMin: invalidConfident)),
          throwsFormatException,
        );
      }
    });

    test('throws FormatException when integer limits are non-positive', () {
      for (final int nonPositive in <int>[0, -1]) {
        expect(
          () => AppConfig.fromJson(validJson(liveMaxFps: nonPositive)),
          throwsFormatException,
        );
        expect(
          () => AppConfig.fromJson(
            validJson(liveStabilizerWindowMs: nonPositive),
          ),
          throwsFormatException,
        );
        expect(
          () => AppConfig.fromJson(validJson(maxCandidates: nonPositive)),
          throwsFormatException,
        );
      }
    });

    test('throws FormatException when required keys are missing or empty', () {
      final List<String> requiredKeys = validJson().keys.toList();
      for (final String key in requiredKeys) {
        final Map<String, dynamic> missing = validJson()..remove(key);
        expect(() => AppConfig.fromJson(missing), throwsFormatException);
      }

      expect(
        () => AppConfig.fromJson(validJson(modelAsset: '   ')),
        throwsFormatException,
      );
      expect(
        () => AppConfig.fromJson(validJson(modelVersion: '')),
        throwsFormatException,
      );
    });

    test('throws FormatException when JSON root is not an object', () {
      expect(
        () => AppConfig.fromJsonString('["not", "an", "object"]'),
        throwsFormatException,
      );
      expect(() => AppConfig.fromJsonString('123'), throwsFormatException);
    });
  });
}
