import 'package:flutter_test/flutter_test.dart';
import 'package:tomasick/features/weather/domain/weather_models.dart';
import 'package:tomasick/features/weather/domain/weather_risk_evaluator.dart';

DailyWeatherBucket _day(
  String date, {
  required double rh,
  required double rain,
}) {
  return DailyWeatherBucket(
    isoDate: date,
    avgHumidity: rh,
    totalPrecipitationMm: rain,
    avgTemperatureC: 24.0,
  );
}

void main() {
  // TC-38 / FR-31
  group('TC-38 WeatherRiskEvaluator thresholds', () {
    test('empty forecast resolves to low risk', () {
      final WeatherRisk risk = WeatherRiskEvaluator.evaluate(
        const <DailyWeatherBucket>[],
      );
      expect(risk.level, WeatherRiskLevel.low);
      expect(risk.relatedClassIds, isEmpty);
    });

    test('RH > 85 and >= 2 consecutive rainy days triggers high risk', () {
      final WeatherRisk risk = WeatherRiskEvaluator.evaluate(
        <DailyWeatherBucket>[
          _day('2026-12-05', rh: 78, rain: 0.4),
          _day('2026-12-06', rh: 86, rain: 1.0),
          _day('2026-12-07', rh: 82, rain: 2.5),
        ],
      );
      expect(risk.level, WeatherRiskLevel.high);
      expect(risk.reason, WeatherRiskReason.highHumidityRainStreak);
      expect(
        risk.relatedClassIds,
        containsAll(<String>['late_blight', 'septoria_spot', 'early_blight']),
      );
    });

    test('RH > 85 with non-consecutive rainy days stays medium', () {
      final WeatherRisk risk = WeatherRiskEvaluator.evaluate(
        <DailyWeatherBucket>[
          _day('2026-12-05', rh: 88, rain: 1.5),
          _day('2026-12-06', rh: 80, rain: 0.9),
          _day('2026-12-07', rh: 84, rain: 2.0),
        ],
      );
      expect(risk.level, WeatherRiskLevel.medium);
      expect(risk.reason, WeatherRiskReason.mediumHumidityAndRain);
      expect(
        risk.relatedClassIds,
        containsAll(<String>['leaf_mold', 'bacterial_spot']),
      );
    });

    test('exact RH 85.0 boundary stays medium even with consecutive rain', () {
      final WeatherRisk risk = WeatherRiskEvaluator.evaluate(
        <DailyWeatherBucket>[
          _day('2026-12-05', rh: 85.0, rain: 3.0),
          _day('2026-12-06', rh: 85.0, rain: 3.0),
          _day('2026-12-07', rh: 70.0, rain: 0.0),
        ],
      );
      expect(risk.level, WeatherRiskLevel.medium);
    });

    test('exact RH 75.0 with sub-1mm rain resolves to low risk, >75 or >=1mm resolves to medium', () {
      final WeatherRisk low = WeatherRiskEvaluator.evaluate(
        <DailyWeatherBucket>[
          _day('2026-12-05', rh: 75.0, rain: 0.99),
          _day('2026-12-06', rh: 72.0, rain: 0.0),
        ],
      );
      expect(low.level, WeatherRiskLevel.low);

      final WeatherRisk medHumOnly = WeatherRiskEvaluator.evaluate(
        <DailyWeatherBucket>[_day('2026-12-05', rh: 76.0, rain: 0.0)],
      );
      expect(medHumOnly.level, WeatherRiskLevel.medium);
      expect(medHumOnly.reason, WeatherRiskReason.mediumHumidity);

      final WeatherRisk medRainOnly = WeatherRiskEvaluator.evaluate(
        <DailyWeatherBucket>[_day('2026-12-05', rh: 68.0, rain: 1.0)],
      );
      expect(medRainOnly.level, WeatherRiskLevel.medium);
      expect(medRainOnly.reason, WeatherRiskReason.mediumRain);
    });
  });
}
