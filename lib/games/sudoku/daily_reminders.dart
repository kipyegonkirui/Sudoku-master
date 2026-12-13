import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// Daily puzzle reminder. Schedules one notification per day at the chosen hour.
class DailyReminders {
  static final _plugin = FlutterLocalNotificationsPlugin();
  static const _id = 1;
  static bool _ready = false;

  static Future<void> _init() async {
    if (_ready) return;
    tzdata.initializeTimeZones();
    final name = await FlutterTimezone.getLocalTimezone();
    tz.setLocalLocation(tz.getLocation(name));
    await _plugin.initialize(
      const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      ),
    );
    _ready = true;
  }

  /// Asks for permission, then schedules the reminder. Returns false if denied.
  static Future<bool> enable(int hour) async {
    await _init();
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    final granted = await android?.requestNotificationsPermission() ?? false;
    if (!granted) return false;
    await _plugin.zonedSchedule(
      _id,
      "Today's Sudoku is ready",
      'Keep your streak alive. Solve today\'s puzzle!',
      _next(hour),
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'daily_reminder',
          'Daily reminder',
          channelDescription: 'Reminds you to solve the daily puzzle',
          importance: Importance.defaultImportance,
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: DateTimeComponents.time,
    );
    return true;
  }

  /// Re-schedules the reminder at app start, only if permission is already granted.
  /// Never shows a permission prompt. Returns false if it could not schedule.
  static Future<bool> reschedule(int hour) async {
    await _init();
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    final allowed = await android?.areNotificationsEnabled() ?? false;
    if (!allowed) return false;
    return enable(hour);
  }

  static Future<void> disable() async {
    await _init();
    await _plugin.cancel(_id);
  }

  static tz.TZDateTime _next(int hour) {
    final now = tz.TZDateTime.now(tz.local);
    var t = tz.TZDateTime(tz.local, now.year, now.month, now.day, hour);
    if (!t.isAfter(now)) t = t.add(const Duration(days: 1));
    return t;
  }
}
