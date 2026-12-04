import 'package:health/health.dart';

import '../data/models.dart';

enum WatchLinkResult { connected, denied, healthConnectMissing, unsupported }

/// Lit les séances de la Huawei Watch Fit 4 dans Health Connect.
///
/// Chemin des données : montre → Huawei Health → Health Sync → Health Connect
/// → Peachy. Les données arrivent donc en différé, après la synchro de la
/// montre (voir l'étude de faisabilité).
class HealthService {
  HealthService([Health? health]) : _health = health ?? Health();

  final Health _health;
  bool _configured = false;

  static const readTypes = [HealthDataType.WORKOUT, HealthDataType.HEART_RATE, HealthDataType.TOTAL_CALORIES_BURNED];

  Future<void> _ensureConfigured() async {
    if (_configured) return;
    await _health.configure();
    _configured = true;
  }

  Future<bool> isHealthConnectInstalled() async {
    await _ensureConfigured();
    final status = await _health.getHealthConnectSdkStatus();
    return status == HealthConnectSdkStatus.sdkAvailable;
  }

  Future<void> openHealthConnectInstall() => _health.installHealthConnect();

  Future<WatchLinkResult> connect() async {
    try {
      if (!await isHealthConnectInstalled()) return WatchLinkResult.healthConnectMissing;
      final ok = await _health.requestAuthorization(
        readTypes,
        permissions: readTypes.map((_) => HealthDataAccess.READ).toList(),
      );
      return ok ? WatchLinkResult.connected : WatchLinkResult.denied;
    } on UnsupportedError {
      return WatchLinkResult.unsupported;
    }
  }

  /// Durée, FC moyenne/max et calories pour une fenêtre de séance.
  Future<WatchStats?> statsFor(DateTime start, DateTime end) async {
    await _ensureConfigured();
    // Marge : la montre démarre souvent un peu avant ou après l'app.
    final from = start.subtract(const Duration(minutes: 15));
    final to = end.add(const Duration(minutes: 15));
    final points = await _health.getHealthDataFromTypes(types: readTypes, startTime: from, endTime: to);
    return summarize(points, start, end);
  }

  /// Calcul pur (testable) à partir des points Health Connect.
  static WatchStats? summarize(List<HealthDataPoint> points, DateTime start, DateTime end) {
    if (points.isEmpty) return null;

    // La séance montre qui chevauche le plus la séance Peachy.
    HealthDataPoint? workout;
    var bestOverlap = Duration.zero;
    for (final p in points.where((p) => p.type == HealthDataType.WORKOUT)) {
      final s = p.dateFrom.isAfter(start) ? p.dateFrom : start;
      final e = p.dateTo.isBefore(end) ? p.dateTo : end;
      final overlap = e.difference(s);
      if (overlap > bestOverlap) {
        bestOverlap = overlap;
        workout = p;
      }
    }
    final winStart = workout?.dateFrom ?? start;
    final winEnd = workout?.dateTo ?? end;
    bool inWindow(HealthDataPoint p) => !p.dateFrom.isBefore(winStart) && !p.dateFrom.isAfter(winEnd);

    final hr = points
        .where((p) => p.type == HealthDataType.HEART_RATE && inWindow(p))
        .map((p) => p.value)
        .whereType<NumericHealthValue>()
        .map((v) => v.numericValue.toDouble())
        .toList();

    int? kcal;
    final wv = workout?.value;
    if (wv is WorkoutHealthValue && wv.totalEnergyBurned != null) {
      kcal = wv.totalEnergyBurned;
    } else {
      final cal = points
          .where((p) => p.type == HealthDataType.TOTAL_CALORIES_BURNED && inWindow(p))
          .map((p) => p.value)
          .whereType<NumericHealthValue>()
          .fold<double>(0, (a, v) => a + v.numericValue.toDouble());
      if (cal > 0) kcal = cal.round();
    }

    final w = workout;
    final workoutMinutes = w?.dateTo.difference(w.dateFrom).inMinutes;
    final stats = WatchStats(
      minutes: workoutMinutes,
      avgHr: hr.isEmpty ? null : (hr.reduce((a, b) => a + b) / hr.length).round(),
      maxHr: hr.isEmpty ? null : hr.reduce((a, b) => a > b ? a : b).round(),
      kcal: kcal,
      source: workout?.sourceName,
    );
    return stats.isEmpty ? null : stats;
  }
}
