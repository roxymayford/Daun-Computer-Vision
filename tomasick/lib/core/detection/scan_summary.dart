import 'confidence_tier.dart';

/// Distinct class candidate and its highest confidence score (`FR-10`).
class CandidateScore {
  /// Creates a [CandidateScore].
  const CandidateScore({required this.classId, required this.score});

  /// Canonical class ID.
  final String classId;

  /// Highest confidence score observed for [classId].
  final double score;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is CandidateScore &&
        other.classId == classId &&
        other.score == score;
  }

  @override
  int get hashCode => Object.hash(classId, score);

  @override
  String toString() => 'CandidateScore(classId: $classId, score: $score)';
}

/// Summarized diagnosis outcome derived from a list of detections (`FR-08..10`).
class ScanSummary {
  /// Creates a [ScanSummary].
  const ScanSummary({
    required this.tier,
    required this.primaryClassId,
    required this.primaryScore,
    required this.candidates,
  });

  /// Confidence tier (`confident`, `uncertain`, or `notDetected`).
  final ConfidenceTier tier;

  /// Primary class ID (`null` when [tier] is [ConfidenceTier.notDetected]).
  final String? primaryClassId;

  /// Confidence score for [primaryClassId] (`null` when not detected).
  final double? primaryScore;

  /// Top distinct candidates ordered by priority/score (length `<= maxCandidates`).
  final List<CandidateScore> candidates;

  /// Ordered class IDs of [candidates].
  List<String> get candidateClassIds =>
      candidates.map((CandidateScore c) => c.classId).toList(growable: false);

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! ScanSummary) return false;
    if (other.tier != tier ||
        other.primaryClassId != primaryClassId ||
        other.primaryScore != primaryScore ||
        other.candidates.length != candidates.length) {
      return false;
    }
    for (int i = 0; i < candidates.length; i++) {
      if (other.candidates[i] != candidates[i]) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hash(
    tier,
    primaryClassId,
    primaryScore,
    Object.hashAll(candidates),
  );

  @override
  String toString() =>
      'ScanSummary(tier: $tier, primaryClassId: $primaryClassId, '
      'primaryScore: $primaryScore, candidates: $candidates)';
}
