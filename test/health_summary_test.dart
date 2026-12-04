import 'package:flutter_test/flutter_test.dart';
import 'package:health/health.dart';
import 'package:peachy/services/health_service.dart';

HealthDataPoint _p(HealthDataType type, HealthValue value, DateTime from, DateTime to) => HealthDataPoint(
  uuid: '${type.name}-${from.millisecondsSinceEpoch}',
  value: value,
  type: type,
  unit: HealthDataUnit.NO_UNIT,
  dateFrom: from,
  dateTo: to,
  sourcePlatform: HealthPlatformType.googleHealthConnect,
  sourceDeviceId: 'd',
  sourceId: 'nl.appyhapps.healthsync',
  sourceName: 'Health Sync',
);

void main() {
  final start = DateTime(2026, 12, 2, 18);
  final end = DateTime(2026, 12, 2, 18, 55);

  test('summarizes the overlapping watch workout', () {
    final points = [
      _p(
        HealthDataType.WORKOUT,
        WorkoutHealthValue(workoutActivityType: HealthWorkoutActivityType.STRENGTH_TRAINING, totalEnergyBurned: 320),
        start.subtract(const Duration(minutes: 2)),
        end.add(const Duration(minutes: 1)),
      ),
      _p(
        HealthDataType.HEART_RATE,
        NumericHealthValue(numericValue: 120),
        start.add(const Duration(minutes: 5)),
        start.add(const Duration(minutes: 5)),
      ),
      _p(
        HealthDataType.HEART_RATE,
        NumericHealthValue(numericValue: 140),
        start.add(const Duration(minutes: 20)),
        start.add(const Duration(minutes: 20)),
      ),
      // Hors fenêtre : ignorée.
      _p(
        HealthDataType.HEART_RATE,
        NumericHealthValue(numericValue: 70),
        start.subtract(const Duration(hours: 1)),
        start.subtract(const Duration(hours: 1)),
      ),
    ];
    final s = HealthService.summarize(points, start, end)!;
    expect(s.minutes, 58);
    expect(s.avgHr, 130);
    expect(s.maxHr, 140);
    expect(s.kcal, 320);
    expect(s.source, 'Health Sync');
  });

  test('falls back to calorie records and session window without a workout', () {
    final points = [
      _p(
        HealthDataType.TOTAL_CALORIES_BURNED,
        NumericHealthValue(numericValue: 100.4),
        start.add(const Duration(minutes: 1)),
        start.add(const Duration(minutes: 20)),
      ),
      _p(
        HealthDataType.TOTAL_CALORIES_BURNED,
        NumericHealthValue(numericValue: 150.2),
        start.add(const Duration(minutes: 21)),
        start.add(const Duration(minutes: 50)),
      ),
    ];
    final s = HealthService.summarize(points, start, end)!;
    expect(s.minutes, isNull);
    expect(s.kcal, 251);
  });

  test('returns null without data', () {
    expect(HealthService.summarize([], start, end), isNull);
  });
}
