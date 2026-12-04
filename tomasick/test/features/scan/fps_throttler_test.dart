import 'package:flutter_test/flutter_test.dart';
import 'package:tomasick/features/scan/domain/fps_throttler.dart';

void main() {
  // TC-04 / FR-03 / NFR-10 / ML-INTEGRATION OQ-2
  group('TC-04 FpsThrottler', () {
    test(
      'caps 600 simulated frames over 10 seconds to <= 100 processed frames',
      () {
        DateTime now = DateTime.utc(2026, 12, 5, 12, 0, 0);
        final throttler = FpsThrottler(maxFps: 10, clock: () => now);

        int accepted = 0;
        // Simulate 60 FPS input stream for 10 seconds (600 frames, ~16.67ms apart).
        for (int frame = 0; frame < 600; frame++) {
          if (throttler.shouldProcess()) {
            accepted++;
          }
          now = now.add(const Duration(microseconds: 16667));
        }

        expect(accepted, lessThanOrEqualTo(100));
        expect(accepted, greaterThanOrEqualTo(80));
      },
    );

    test('reset allows the next frame immediately', () {
      DateTime now = DateTime.utc(2026, 12, 5, 12, 0, 0);
      final throttler = FpsThrottler(maxFps: 10, clock: () => now);

      expect(throttler.shouldProcess(), isTrue);
      now = now.add(const Duration(milliseconds: 20));
      expect(throttler.shouldProcess(), isFalse);

      throttler.reset();
      expect(throttler.shouldProcess(), isTrue);
    });
  });
}
