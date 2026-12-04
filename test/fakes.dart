import 'package:peachy/data/models.dart';
import 'package:peachy/services/health_service.dart';
import 'package:peachy/services/notification_service.dart';

class FakeHealth extends HealthService {
  WatchStats? stats;
  WatchLinkResult linkResult = WatchLinkResult.connected;
  int calls = 0;

  @override
  Future<WatchLinkResult> connect() async => linkResult;

  @override
  Future<WatchStats?> statsFor(DateTime start, DateTime end) async {
    calls++;
    return stats;
  }
}

class FakeNotifications extends NotificationService {
  final restScheduled = <DateTime>[];
  int restCancelled = 0;
  Set<int>? reminderDays;
  bool remindersCancelled = false;

  @override
  Future<void> init() async {}

  @override
  Future<bool> requestPermission() async => true;

  @override
  Future<void> scheduleRestEnd({required DateTime at, String? exerciseName, String? next}) async =>
      restScheduled.add(at);

  @override
  Future<void> cancelRest() async => restCancelled++;

  @override
  Future<void> scheduleWorkoutReminders({required Set<int> days, required int hour, required int minute}) async =>
      reminderDays = days;

  @override
  Future<void> cancelWorkoutReminders() async => remindersCancelled = true;
}
