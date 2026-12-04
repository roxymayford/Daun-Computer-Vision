import 'package:flutter_test/flutter_test.dart';
import 'package:tomasick/core/config/app_config.dart';
import 'package:tomasick/core/detection/confidence_tier.dart';
import 'package:tomasick/core/detection/live_detection.dart';
import 'package:tomasick/core/detection/scan_summary.dart';
import 'package:tomasick/features/scan/domain/live_stabilizer.dart';

const AppConfig _testConfig = AppConfig(
  modelAsset: 'assets/models/best.tflite',
  modelVersion: 'yolo26n-E3_n_640-e2e-w8a32-2026-12-04',
  pluginConfThreshold: 0.35,
  tierConfidentMin: 0.65,
  tierUncertainMin: 0.35,
  liveMaxFps: 10,
  liveStabilizerWindowMs: 1000,
  maxCandidates: 2,
);

LiveDetection _live(String classId, double score) {
  return LiveDetection(
    classId: classId,
    score: score,
    box: const NormalizedBox(left: 0.1, top: 0.1, right: 0.6, bottom: 0.6),
  );
}

void main() {
  // TC-05 / FR-04 / FR-08 / FR-09
  group('TC-05 LiveStabilizer sliding window', () {
    test(
      'does not flicker on oscillating frames until a strict majority forms',
      () {
        DateTime now = DateTime.utc(2026, 12, 5, 10, 0, 0);
        final LiveStabilizer stabilizer = LiveStabilizer(
          config: _testConfig,
          clock: () => now,
        );

        // Frame 1 (0 ms): early_blight becomes immediate majority (1/1).
        final ScanSummary s1 = stabilizer.addFrame(<LiveDetection>[
          _live('early_blight', 0.81),
        ]);
        expect(s1.primaryClassId, 'early_blight');
        expect(s1.tier, ConfidenceTier.confident);

        // Frame 2 (200 ms): late_blight arrives (1 vs 1 tie -> hold early_blight).
        now = now.add(const Duration(milliseconds: 200));
        final ScanSummary s2 = stabilizer.addFrame(<LiveDetection>[
          _live('late_blight', 0.78),
        ]);
        expect(s2.primaryClassId, 'early_blight');

        // Frame 3 (400 ms): early_blight again (2 vs 1 -> early_blight).
        now = now.add(const Duration(milliseconds: 200));
        final ScanSummary s3 = stabilizer.addFrame(<LiveDetection>[
          _live('early_blight', 0.84),
        ]);
        expect(s3.primaryClassId, 'early_blight');

        // Frame 4 (600 ms): late_blight (2 vs 2 tie -> hold early_blight).
        now = now.add(const Duration(milliseconds: 200));
        final ScanSummary s4 = stabilizer.addFrame(<LiveDetection>[
          _live('late_blight', 0.80),
        ]);
        expect(s4.primaryClassId, 'early_blight');

        // Frame 5 (800 ms): late_blight (3 late_blight vs 2 early_blight -> switch).
        now = now.add(const Duration(milliseconds: 200));
        final ScanSummary s5 = stabilizer.addFrame(<LiveDetection>[
          _live('late_blight', 0.85),
        ]);
        expect(s5.primaryClassId, 'late_blight');
        expect(s5.primaryScore, 0.85);
        expect(s5.tier, ConfidenceTier.confident);
      },
    );

    test('prunes samples older than 1000 ms sliding window', () {
      DateTime now = DateTime.utc(2026, 12, 5, 10, 0, 0);
      final LiveStabilizer stabilizer = LiveStabilizer(
        config: _testConfig,
        clock: () => now,
      );

      stabilizer.addFrame(<LiveDetection>[_live('early_blight', 0.82)]);
      now = now.add(const Duration(milliseconds: 100));
      stabilizer.addFrame(<LiveDetection>[_live('early_blight', 0.80)]);

      // Jump past 1000 ms so both early_blight samples expire.
      now = now.add(const Duration(milliseconds: 1050));
      final ScanSummary next = stabilizer.addFrame(<LiveDetection>[
        _live('septoria_spot', 0.72),
      ]);
      expect(next.primaryClassId, 'septoria_spot');
      expect(next.tier, ConfidenceTier.confident);
    });

    test('returns to notDetected when below-threshold/empty frames become majority', () {
      DateTime now = DateTime.utc(2026, 12, 5, 10, 0, 0);
      final LiveStabilizer stabilizer = LiveStabilizer(
        config: _testConfig,
        clock: () => now,
      );

      stabilizer.addFrame(<LiveDetection>[_live('bacterial_spot', 0.76)]);

      now = now.add(const Duration(milliseconds: 150));
      final ScanSummary tie = stabilizer.addFrame(<LiveDetection>[
        _live('bacterial_spot', 0.20),
      ]);
      expect(tie.primaryClassId, 'bacterial_spot');

      now = now.add(const Duration(milliseconds: 150));
      final ScanSummary empty = stabilizer.addFrame(const <LiveDetection>[]);
      expect(empty.tier, ConfidenceTier.notDetected);
      expect(empty.primaryClassId, isNull);
    });

    test(
      'applies FR-09 disease priority over healthy and clears on reset()',
      () {
        final DateTime now = DateTime.utc(2026, 12, 5, 10, 0, 0);
        final LiveStabilizer stabilizer = LiveStabilizer(
          config: _testConfig,
          clock: () => now,
        );

        final ScanSummary summary = stabilizer.addFrame(<LiveDetection>[
          _live('healthy', 0.90),
          _live('early_blight', 0.50),
        ]);
        expect(summary.primaryClassId, 'early_blight');
        expect(summary.tier, ConfidenceTier.uncertain);

        stabilizer.reset();
        expect(stabilizer.currentSummary, LiveStabilizer.emptySummary);
      },
    );
  });
}
