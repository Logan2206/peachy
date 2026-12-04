import 'dart:ui' show Color;

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// Notifications du téléphone. Huawei Health les relaie sur la Watch Fit 4
/// (activer Peachy dans Huawei Health > Appareils > Notifications), ce qui
/// donne le rappel de repos au poignet sans app sur la montre.
class NotificationService {
  NotificationService([FlutterLocalNotificationsPlugin? plugin])
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;
  bool _ready = false;

  static const _restId = 1;
  static const _reminderBase = 100; // 101..107 = lundi..dimanche

  static const _restChannel = AndroidNotificationDetails(
    'peachy_rest',
    'Minuteur de repos',
    channelDescription: 'Fin du repos entre deux séries (relayé sur la montre)',
    importance: Importance.max,
    priority: Priority.high,
    category: AndroidNotificationCategory.alarm,
    color: Color(0xFFFF8A5B),
  );

  static const _reminderChannel = AndroidNotificationDetails(
    'peachy_reminders',
    'Rappels de séance',
    channelDescription: 'Rappels des jours d’entraînement',
    importance: Importance.high,
    priority: Priority.high,
    color: Color(0xFFFF8A5B),
  );

  Future<void> init() async {
    if (_ready) return;
    tzdata.initializeTimeZones();
    try {
      final info = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(info.identifier));
    } catch (e) {
      debugPrint('Fuseau horaire par défaut : $e');
    }
    await _plugin.initialize(
      settings: const InitializationSettings(android: AndroidInitializationSettings('@mipmap/ic_launcher')),
    );
    _ready = true;
  }

  AndroidFlutterLocalNotificationsPlugin? get _android =>
      _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();

  Future<bool> requestPermission() async {
    await init();
    final granted = await _android?.requestNotificationsPermission() ?? false;
    await _android?.requestExactAlarmsPermission();
    return granted;
  }

  Future<void> scheduleRestEnd({required DateTime at, String? exerciseName, String? next}) async {
    await init();
    await _plugin.cancel(id: _restId);
    await _plugin.zonedSchedule(
      id: _restId,
      scheduledDate: tz.TZDateTime.from(at, tz.local),
      notificationDetails: const NotificationDetails(android: _restChannel),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      title: 'Repos terminé, ma pêche !',
      body: next == null ? 'C’est reparti 🍑' : 'Ensuite : $next',
    );
  }

  Future<void> cancelRest() async {
    if (!_ready) return;
    await _plugin.cancel(id: _restId);
  }

  Future<void> scheduleWorkoutReminders({required Set<int> days, required int hour, required int minute}) async {
    await init();
    await cancelWorkoutReminders();
    final now = tz.TZDateTime.now(tz.local);
    for (final day in days) {
      var date = tz.TZDateTime(tz.local, now.year, now.month, now.day, hour, minute);
      while (date.weekday != day || date.isBefore(now)) {
        date = date.add(const Duration(days: 1));
      }
      await _plugin.zonedSchedule(
        id: _reminderBase + day,
        scheduledDate: date,
        notificationDetails: const NotificationDetails(android: _reminderChannel),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
        title: 'C’est l’heure du booty 🍑',
        body: 'Ta séance t’attend. On fait monter la pêche ?',
      );
    }
  }

  Future<void> cancelWorkoutReminders() async {
    await init();
    for (var d = 1; d <= 7; d++) {
      await _plugin.cancel(id: _reminderBase + d);
    }
  }
}
