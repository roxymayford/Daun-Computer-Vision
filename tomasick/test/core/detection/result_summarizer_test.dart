import 'package:flutter_test/flutter_test.dart';
import 'package:tomasick/core/config/app_config.dart';
import 'package:tomasick/core/detection/confidence_tier.dart';
import 'package:tomasick/core/detection/detection.dart';
import 'package:tomasick/core/detection/live_detection.dart';
import 'package:tomasick/core/detection/result_summarizer.dart';
import 'package:tomasick/core/detection/scan_summary.dart';

const AppConfig _defaultConfig = AppConfig(
  modelAsset: 'assets/models/best.tflite',
  modelVersion: 'yolo26n-E3_n_640-e2e-w8a32-2026-12-04',
  pluginConfThreshold: 0.35,
  tierConfidentMin: 0.65,
  tierUncertainMin: 0.35,
  liveMaxFps: 10,
  liveStabilizerWindowMs: 1000,
  maxCandidates: 2,
);

Detection _det(String classId, double score) {
  return Detection(
    classId: classId,
    score: score,
    box: const BoxRect(left: 10, top: 10, right: 110, bottom: 110),
    normalizedBox: const NormalizedBox(
      left: 0.1,
      top: 0.1,
      right: 0.5,
      bottom: 0.5,
    ),
  );
}

void main() {
  const ConfigResultSummarizer summarizer = ConfigResultSummarizer(
    _defaultConfig,
  );

  // TC-09 / FR-08
  group('TC-09 Confidence tier thresholds', () {
    test('maps boundary scores 0.70 / 0.65 / 0.64 / 0.35 / 0.34 correctly', () {
      expect(
        summarizer.summarize(<Detection>[_det('early_blight', 0.70)]).tier,
        ConfidenceTier.confident,
      );
      expect(
        summarizer.summarize(<Detection>[_det('early_blight', 0.65)]).tier,
        ConfidenceTier.confident,
      );
      expect(
        summarizer.summarize(<Detection>[_det('early_blight', 0.64)]).tier,
        ConfidenceTier.uncertain,
      );
      expect(
        summarizer.summarize(<Detection>[_det('early_blight', 0.35)]).tier,
        ConfidenceTier.uncertain,
      );

      final ScanSummary below = summarizer.summarize(<Detection>[
        _det('early_blight', 0.34),
      ]);
      expect(below.tier, ConfidenceTier.notDetected);
      expect(below.primaryClassId, isNull);
      expect(below.primaryScore, isNull);
      expect(below.candidates, isEmpty);
    });

    test('empty detections yields notDetected', () {
      final ScanSummary empty = summarizer.summarize(const <Detection>[]);
      expect(empty.tier, ConfidenceTier.notDetected);
      expect(empty.primaryClassId, isNull);
      expect(empty.candidates, isEmpty);
    });
  });

  // TC-10 & TC-11 / FR-09
  group('TC-10 & TC-11 Multi-box disease priority over healthy', () {
    test(
      'TC-10: prioritizes disease at 0.50 over healthy at 0.90 (uncertain)',
      () {
        final ScanSummary summary = summarizer.summarize(<Detection>[
          _det('healthy', 0.90),
          _det('early_blight', 0.50),
        ]);

        expect(summary.primaryClassId, 'early_blight');
        expect(summary.primaryScore, 0.50);
        expect(summary.tier, ConfidenceTier.uncertain);
      },
    );

    test(
      'TC-11: ignores disease below 0.35 and keeps healthy at 0.90 (confident)',
      () {
        final ScanSummary summary = summarizer.summarize(<Detection>[
          _det('healthy', 0.90),
          _det('early_blight', 0.30),
        ]);

        expect(summary.primaryClassId, 'healthy');
        expect(summary.primaryScore, 0.90);
        expect(summary.tier, ConfidenceTier.confident);
      },
    );
  });

  // TC-12 / FR-10
  group('TC-12 Uncertain candidate deduplication & max limit', () {
    test(
      'keeps at most 2 distinct highest-scoring classes when 3 classes appear',
      () {
        final ScanSummary summary = summarizer.summarize(<Detection>[
          _det('septoria_spot', 0.42),
          _det('early_blight', 0.58),
          _det('early_blight', 0.49),
          _det('target_spot', 0.51),
          _det('target_spot', 0.40),
        ]);

        expect(summary.tier, ConfidenceTier.uncertain);
        expect(summary.primaryClassId, 'early_blight');
        expect(summary.primaryScore, 0.58);
        expect(summary.candidates, const <CandidateScore>[
          CandidateScore(classId: 'early_blight', score: 0.58),
          CandidateScore(classId: 'target_spot', score: 0.51),
        ]);
      },
    );
  });
}
