import 'weather_models.dart';
import 'weather_thresholds.dart';

/// Pure-Dart heuristic evaluator turning 3-day Open-Meteo forecasts into
/// a foliar disease risk indicator (`FR-31`, `TC-38`).
abstract final class WeatherRiskEvaluator {
  /// Evaluates 3-day [buckets] against [WeatherThresholds].
  static WeatherRisk evaluate(List<DailyWeatherBucket> buckets) {
    if (buckets.isEmpty) {
      return const WeatherRisk(
        level: WeatherRiskLevel.low,
        reason: WeatherRiskReason.lowNormal,
        relatedClassIds: <String>[],
        maxDailyAvgHumidity: 0,
        rainyDaysCount: 0,
        maxConsecutiveRainDays: 0,
      );
    }

    double maxHumidity = 0;
    int rainyDays = 0;
    int streak = 0;
    int maxStreak = 0;

    for (final DailyWeatherBucket day in buckets) {
      if (day.avgHumidity > maxHumidity) {
        maxHumidity = day.avgHumidity;
      }
      if (day.totalPrecipitationMm >= WeatherThresholds.rainDayMm) {
        rainyDays++;
        streak++;
        if (streak > maxStreak) {
          maxStreak = streak;
        }
      } else {
        streak = 0;
      }
    }

    if (maxHumidity > WeatherThresholds.highHumidity &&
        maxStreak >= WeatherThresholds.highRainStreakDays) {
      return WeatherRisk(
        level: WeatherRiskLevel.high,
        reason: WeatherRiskReason.highHumidityRainStreak,
        relatedClassIds: const <String>[
          'late_blight',
          'septoria_spot',
          'early_blight',
        ],
        maxDailyAvgHumidity: maxHumidity,
        rainyDaysCount: rainyDays,
        maxConsecutiveRainDays: maxStreak,
      );
    }

    final bool mediumHumidityHit =
        maxHumidity > WeatherThresholds.mediumHumidity;
    final bool rainHit = rainyDays >= 1;
    if (mediumHumidityHit || rainHit) {
      final WeatherRiskReason reason = mediumHumidityHit && rainHit
          ? WeatherRiskReason.mediumHumidityAndRain
          : mediumHumidityHit
          ? WeatherRiskReason.mediumHumidity
          : WeatherRiskReason.mediumRain;

      return WeatherRisk(
        level: WeatherRiskLevel.medium,
        reason: reason,
        relatedClassIds: const <String>['leaf_mold', 'bacterial_spot'],
        maxDailyAvgHumidity: maxHumidity,
        rainyDaysCount: rainyDays,
        maxConsecutiveRainDays: maxStreak,
      );
    }

    return WeatherRisk(
      level: WeatherRiskLevel.low,
      reason: WeatherRiskReason.lowNormal,
      relatedClassIds: const <String>[],
      maxDailyAvgHumidity: maxHumidity,
      rainyDaysCount: rainyDays,
      maxConsecutiveRainDays: maxStreak,
    );
  }
}
