import '../config/app_config.dart';
import 'class_ids.dart';
import 'confidence_tier.dart';
import 'detection.dart';
import 'scan_summary.dart';

/// Summarizes raw detections into a single [ScanSummary] (`FR-08`, `FR-09`, `FR-10`).
abstract class ResultSummarizer {
  /// Computes the [ScanSummary] for [detections].
  ScanSummary summarize(List<Detection> detections);
}

/// Threshold-driven implementation backed by [AppConfig].
class ConfigResultSummarizer implements ResultSummarizer {
  /// Creates a [ConfigResultSummarizer] using thresholds from [config].
  const ConfigResultSummarizer(this.config);

  /// Active application configuration.
  final AppConfig config;

  @override
  ScanSummary summarize(List<Detection> detections) {
    final Map<String, double> bestByClass = <String, double>{};
    for (final Detection detection in detections) {
      if (!detection.score.isFinite ||
          detection.score < config.tierUncertainMin) {
        continue;
      }
      final double? existing = bestByClass[detection.classId];
      if (existing == null || detection.score > existing) {
        bestByClass[detection.classId] = detection.score;
      }
    }

    if (bestByClass.isEmpty) {
      return const ScanSummary(
        tier: ConfidenceTier.notDetected,
        primaryClassId: null,
        primaryScore: null,
        candidates: <CandidateScore>[],
      );
    }

    final List<CandidateScore> sorted =
        bestByClass.entries
            .map(
              (MapEntry<String, double> entry) =>
                  CandidateScore(classId: entry.key, score: entry.value),
            )
            .toList(growable: false)
          ..sort(_compareCandidates);

    // FR-09: Prefer any disease class >= tierUncertainMin over `healthy`.
    CandidateScore primary = sorted.first;
    for (final CandidateScore candidate in sorted) {
      if (!isHealthyClass(candidate.classId)) {
        primary = candidate;
        break;
      }
    }

    // FR-08: Tier depends on the selected primary class score.
    final ConfidenceTier tier = primary.score >= config.tierConfidentMin
        ? ConfidenceTier.confident
        : ConfidenceTier.uncertain;

    // FR-10: Keep at most `maxCandidates` distinct classes starting with primary.
    final int limit = config.maxCandidates < 1 ? 1 : config.maxCandidates;
    final List<CandidateScore> candidates = <CandidateScore>[primary];
    for (final CandidateScore candidate in sorted) {
      if (candidates.length >= limit) break;
      if (candidate.classId == primary.classId) continue;
      candidates.add(candidate);
    }

    return ScanSummary(
      tier: tier,
      primaryClassId: primary.classId,
      primaryScore: primary.score,
      candidates: List<CandidateScore>.unmodifiable(candidates),
    );
  }

  static int _compareCandidates(CandidateScore a, CandidateScore b) {
    final int scoreOrder = b.score.compareTo(a.score);
    if (scoreOrder != 0) return scoreOrder;

    final int indexA = canonicalClassIds.indexOf(a.classId);
    final int indexB = canonicalClassIds.indexOf(b.classId);
    if (indexA >= 0 && indexB >= 0 && indexA != indexB) {
      return indexA.compareTo(indexB);
    }
    if (indexA >= 0 && indexB < 0) return -1;
    if (indexB >= 0 && indexA < 0) return 1;
    return a.classId.compareTo(b.classId);
  }
}
