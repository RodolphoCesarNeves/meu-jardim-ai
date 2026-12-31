import 'dart:async';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../../plants/domain/plant.dart';

class CareNotificationService {
  CareNotificationService._();

  static final CareNotificationService instance = CareNotificationService._();
  static const _careEnabledKey = 'meu_jardim_ai.notifications.local_care_enabled.v1';
  static const _overdueEnabledKey = 'meu_jardim_ai.notifications.overdue';
  static const _timeKey = 'meu_jardim_ai.notifications.time';
  static const channelId = 'plant_care_reminders';
  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  Future<void> _queue = Future<void>.value();
  bool _initialized = false;

  static int notificationId(String plantId, String taskId) {
    // Stable FNV-1a 32-bit identifier; unlike String.hashCode it is
    // deterministic across app launches and platforms.
    var hash = 0x811c9dc5;
    for (final unit in '$plantId::$taskId'.codeUnits) {
      hash ^= unit;
      hash = (hash * 0x01000193) & 0x7fffffff;
    }
    return hash == 0 ? 1 : hash;
  }

  Future<void> initialize() async {
    if (_initialized) return;
    tz_data.initializeTimeZones();
    try {
      final zone = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(zone.identifier));
    } catch (_) {
      // Keep the timezone package's UTC fallback if the OS timezone cannot
      // be resolved. Scheduling still works and never guesses a region.
      tz.setLocalLocation(tz.UTC);
    }
    const settings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS: DarwinInitializationSettings(),
    );
    await _plugin.initialize(settings);
    _initialized = true;
  }

  Future<bool> requestPermission() async {
    await initialize();
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    final granted = await android?.requestNotificationsPermission();
    return granted ?? true;
  }

  Future<void> synchronize(List<Plant> plants) {
    // Serialize rebuilds: rapid edits must not race cancel/schedule calls.
    _queue = _queue.catchError((_) {}).then((_) => _synchronize(plants));
    return _queue;
  }

  Future<void> _synchronize(List<Plant> plants) async {
    await initialize();
    final preferences = await SharedPreferences.getInstance();
    final enabled = preferences.getBool(_careEnabledKey) ?? false;
    if (!enabled) {
      await _plugin.cancelAll();
      return;
    }

    final overdueEnabled = preferences.getBool(_overdueEnabledKey) ?? true;
    final time = _parseTime(preferences.getString(_timeKey) ?? '09:00');
    final now = tz.TZDateTime.now(tz.local);
    await _plugin.cancelAll();

    for (final plant in plants.where((item) => !item.isArchived)) {
      for (final task in plant.careTasks) {
        if (task.isPaused || task.isCompleted) continue;
        final due = task.nextDueAt;
        var scheduled = tz.TZDateTime(
          tz.local, due.year, due.month, due.day, time.hour, time.minute,
        );
        if (scheduled.isBefore(now)) {
          if (!task.isOverdue || !overdueEnabled) continue;
          scheduled = now.add(const Duration(minutes: 1));
        }
        await _plugin.zonedSchedule(
          notificationId(plant.id, task.id),
          'Hora de cuidar: ${plant.name}',
          '${task.title} • ${task.category}',
          scheduled,
          const NotificationDetails(
            android: AndroidNotificationDetails(
              channelId,
              'Cuidados das plantas',
              channelDescription: 'Lembretes locais de rega, poda e outros cuidados.',
              importance: Importance.high,
              priority: Priority.high,
            ),
            iOS: DarwinNotificationDetails(),
          ),
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          payload: plant.id,
        );
      }
    }
  }

  static ({int hour, int minute}) _parseTime(String value) {
    final parts = value.split(':');
    if (parts.length != 2) return (hour: 9, minute: 0);
    final hour = int.tryParse(parts[0]);
    final minute = int.tryParse(parts[1]);
    if (hour == null || minute == null ||
        hour < 0 || hour > 23 || minute < 0 || minute > 59) {
      return (hour: 9, minute: 0);
    }
    return (hour: hour, minute: minute);
  }
}
