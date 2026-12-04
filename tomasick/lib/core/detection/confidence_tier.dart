/// Confidence tier derived from detection score thresholds (`FR-08`).
enum ConfidenceTier {
  /// Primary detection score `>= tierConfidentMin` (default `0.65`).
  confident,

  /// Primary detection score in `[tierUncertainMin, tierConfidentMin)`.
  uncertain,

  /// No detection met `tierUncertainMin` (default `0.35`).
  notDetected,
}
