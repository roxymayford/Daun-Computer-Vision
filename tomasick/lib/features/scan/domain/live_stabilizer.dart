import '../../../core/config/app_config.dart';
import '../../../core/detection/confidence_tier.dart';
import '../../../core/detection/detection.dart';
import '../../../core/detection/live_detection.dart';
import '../../../core/detection/result_summarizer.dart';
import '../../../core/detection/scan_summary.dart';

class _FrameSample {
  const _FrameSample({required this.timestamp, required this.summary});

  final DateTime timestamp;
  final ScanSummary summary;
}

/// Stabilizes live detection labels over a sliding time window (`FR-04`, `TC-05`).
class LiveStabilizer {
  /// Creates a [LiveStabilizer] backed by [config.liveStabilizerWindowMs].
  LiveStabilizer({
    required this.config,
    ResultSummarizer? summarizer,
    DateTime Function()? clock,
  }) : _summarizer = summarizer ?? ConfigResultSummarizer(config),
       _clock = clock ?? DateTime.now;

  /// Neutral empty summary shown when no leaf is detected.
  static const ScanSummary emptySummary = ScanSummary(
    tier: ConfidenceTier.notDetected,
    primaryClassId: null,
    primaryScore: null,
    candidates: <CandidateScore>[],
  );

  /// Active threshold and window configuration.
  final AppConfig config;

  final ResultSummarizer _summarizer;
  final DateTime Function() _clock;
  final List<_FrameSample> _samples = <_FrameSample>[];

  ScanSummary _currentSummary = emptySummary;

  /// Latest stabilized summary for `SCR-02` bottom live panel.
  ScanSummary get currentSummary => _currentSummary;

  /// Records detections from one live frame and returns the stabilized [ScanSummary].
  ScanSummary addFrame(List<LiveDetection> detections, {DateTime? at}) {
    final DateTime now = at ?? _clock();
    final ScanSummary frameSummary = _summarizeFrame(detections);

    _samples.removeWhere((_FrameSample sample) {
      if (now.isBefore(sample.timestamp)) {
        return true;
      }
      final int ageMs = now.difference(sample.timestamp).inMilliseconds;
      return ageMs > config.liveStabilizerWindowMs;
    });

    _samples.add(_FrameSample(timestamp: now, summary: frameSummary));

    final Map<String?, int> counts = <String?, int>{};
    for (final _FrameSample sample in _samples) {
      final String? key = sample.summary.primaryClassId;
      counts[key] = (counts[key] ?? 0) + 1;
    }

    String? majorityKey;
    bool hasMajority = false;
    final int sampleCount = _samples.length;
    for (final MapEntry<String?, int> entry in counts.entries) {
      if (entry.value * 2 > sampleCount) {
        majorityKey = entry.key;
        hasMajority = true;
        break;
      }
    }

    if (hasMajority) {
      _currentSummary = _latestSummaryForClass(majorityKey) ?? emptySummary;
    } else {
      final ScanSummary? refreshed = _latestSummaryForClass(
        _currentSummary.primaryClassId,
      );
      if (refreshed != null) {
        _currentSummary = refreshed;
      }
    }

    return _currentSummary;
  }

  /// Clears buffered samples and resets [currentSummary] to [emptySummary].
  void reset() {
    _samples.clear();
    _currentSummary = emptySummary;
  }

  ScanSummary _summarizeFrame(List<LiveDetection> detections) {
    if (detections.isEmpty) {
      return emptySummary;
    }
    final List<Detection> converted = detections
        .map(
          (LiveDetection d) => Detection(
            classId: d.classId,
            score: d.score,
            box: BoxRect(
              left: d.box.left,
              top: d.box.top,
              right: d.box.right,
              bottom: d.box.bottom,
            ),
            normalizedBox: d.box,
          ),
        )
        .toList(growable: false);
    return _summarizer.summarize(converted);
  }

  ScanSummary? _latestSummaryForClass(String? classId) {
    for (int i = _samples.length - 1; i >= 0; i--) {
      final ScanSummary candidate = _samples[i].summary;
      if (candidate.primaryClassId == classId) {
        return candidate;
      }
    }
    return null;
  }
}
