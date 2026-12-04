/// Time-based gate capping live detection processing to at most [maxFps]
/// callbacks per second (`FR-03`, `TC-04`, `ML-INTEGRATION` OQ-2).
class FpsThrottler {
  /// Creates an [FpsThrottler] enforcing [maxFps] > 0.
  FpsThrottler({required this.maxFps, DateTime Function()? clock})
    : assert(maxFps > 0, 'maxFps must be greater than zero.'),
      _clock = clock ?? DateTime.now;

  /// Maximum allowed frames per second.
  final int maxFps;

  final DateTime Function() _clock;
  DateTime? _lastAcceptedAt;

  /// Minimum interval between consecutive accepted frames.
  Duration get minInterval =>
      Duration(microseconds: (Duration.microsecondsPerSecond / maxFps).round());

  /// Returns `true` when enough time has elapsed since the previous accepted
  /// frame, recording the current timestamp.
  bool shouldProcess() {
    final DateTime now = _clock();
    final DateTime? previous = _lastAcceptedAt;
    if (previous == null || now.difference(previous) >= minInterval) {
      _lastAcceptedAt = now;
      return true;
    }
    return false;
  }

  /// Clears stored throttle timing so the next frame is accepted immediately.
  void reset() {
    _lastAcceptedAt = null;
  }
}
