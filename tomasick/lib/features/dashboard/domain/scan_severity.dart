import '../../../core/detection/confidence_tier.dart';
import '../../disease_info/domain/disease_info.dart';
import '../../history/domain/scan_record.dart';

/// Qualitative dashboard severity derived at runtime from [ScanRecord] (`ADR-15`).
enum ScanSeverity {
  /// Confident healthy leaf.
  healthy,

  /// Confident low/medium severity disease.
  medium,

  /// Confident high severity disease requiring prompt follow-up.
  high,

  /// Uncertain result needing a clearer retake.
  uncertain,
}

/// Resolves [DiseaseSeverity] for a canonical `classId`.
typedef DiseaseSeverityLookup = DiseaseSeverity Function(String classId);

/// Derives [ScanSeverity] from [scan]'s tier and [lookup] (`ADR-15`).
ScanSeverity severityOf(ScanRecord scan, DiseaseSeverityLookup lookup) {
  if (scan.tier != ConfidenceTier.confident) {
    return ScanSeverity.uncertain;
  }
  return switch (lookup(scan.primaryClassId)) {
    DiseaseSeverity.none => ScanSeverity.healthy,
    DiseaseSeverity.high => ScanSeverity.high,
    DiseaseSeverity.low || DiseaseSeverity.medium => ScanSeverity.medium,
  };
}
