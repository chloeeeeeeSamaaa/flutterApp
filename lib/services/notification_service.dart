import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest_all.dart' as tz_data;
import '../utils/app_constants.dart';

class NotificationService {
  static final NotificationService _instance =
      NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  Future<void> initialize() async {
    // Set up timezone for exact-time scheduling
    tz_data.initializeTimeZones();
    final localTzInfo = await FlutterTimezone.getLocalTimezone();
    tz.setLocalLocation(tz.getLocation(localTzInfo.identifier));

    const android =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const ios = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );
    await _plugin.initialize(
      const InitializationSettings(android: android, iOS: ios),
    );
  }

  Future<void> requestPermissions() async {
    await _plugin
        .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin>()
        ?.requestPermissions(
          alert: true,
          badge: true,
          sound: true,
        );

    final androidPlugin = _plugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();

    // POST_NOTIFICATIONS permission (Android 13+)
    await androidPlugin?.requestNotificationsPermission();

    // SCHEDULE_EXACT_ALARM permission (Android 12+).
    // Without this, zonedSchedule with exactAllowWhileIdle
    // silently fails on API 31+ devices.
    await androidPlugin?.requestExactAlarmsPermission();
  }

  // ── Immediate notifications ────────────────────────────

  Future<void> showSessionCompleteNotification({
    required String label,
    required int durationMinutes,
  }) async {
    const androidDetails = AndroidNotificationDetails(
      'focus_session_channel',
      'Focus Sessions',
      channelDescription:
          'Notifications for completed focus sessions',
      importance: Importance.high,
      priority: Priority.high,
      playSound: true,
      enableVibration: true,
    );

    await _plugin.show(
      0,
      '⚡ Session Complete!',
      '$label — $durationMinutes minutes logged.',
      const NotificationDetails(
        android: androidDetails,
        iOS: DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      ),
    );
  }

  Future<void> showBreakCompleteNotification() async {
    const androidDetails = AndroidNotificationDetails(
      'break_channel',
      'Break Reminders',
      channelDescription: 'Notifications when break is over',
      importance: Importance.defaultImportance,
      priority: Priority.defaultPriority,
    );

    await _plugin.show(
      1,
      '☕ Break Over',
      "Ready to focus again? Let's go!",
      const NotificationDetails(
        android: androidDetails,
        iOS: DarwinNotificationDetails(),
      ),
    );
  }

  // ── Scheduled daily reminders (exact AlarmManager) ─────

  Future<void> scheduleMorningReminder({
    int hour = 8,
    int minute = 0,
  }) async {
    await _plugin.cancel(2);

    const androidDetails = AndroidNotificationDetails(
      'morning_channel',
      'Morning Reminder',
      channelDescription: 'Daily morning intention reminder',
      importance: Importance.high,
      priority: Priority.high,
      playSound: true,
      enableVibration: true,
    );

    await _plugin.zonedSchedule(
      2,
      '🌅 Good morning!',
      'Set your intention for today.',
      _nextInstanceOfTime(hour, minute),
      const NotificationDetails(
        android: androidDetails,
        iOS: DarwinNotificationDetails(
          presentAlert: true,
          presentSound: true,
        ),
      ),
      // Uses Android AlarmManager exact alarm — fires at the
      // precise time even when the device is in idle/doze mode.
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
    );

    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(
        AppConstants.prefMorningReminderTime, hour * 60 + minute);
    await prefs.setBool(
        AppConstants.prefNotificationsEnabled, true);
  }

  Future<void> scheduleEveningReminder({
    int hour = 20,
    int minute = 0,
  }) async {
    await _plugin.cancel(3);

    const androidDetails = AndroidNotificationDetails(
      'evening_channel',
      'Evening Reflection',
      channelDescription: 'Daily evening reflection reminder',
      importance: Importance.high,
      priority: Priority.high,
      playSound: true,
      enableVibration: true,
    );

    await _plugin.zonedSchedule(
      3,
      '🌙 Time to reflect',
      'Write your evening reflection.',
      _nextInstanceOfTime(hour, minute),
      const NotificationDetails(
        android: androidDetails,
        iOS: DarwinNotificationDetails(
          presentAlert: true,
          presentSound: true,
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
    );

    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(
        AppConstants.prefEveningReminderTime, hour * 60 + minute);
  }

  // Builds the next TZDateTime for the given hour:minute in the
  // device's local timezone. If that time already passed today,
  // schedules for tomorrow.
  tz.TZDateTime _nextInstanceOfTime(int hour, int minute) {
    final now = tz.TZDateTime.now(tz.local);
    var scheduled = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );
    if (scheduled.isBefore(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }
    return scheduled;
  }

  // ── Prefs helpers ──────────────────────────────────────

  Future<List<int>> getSavedMorningTimeRaw() async {
    final prefs = await SharedPreferences.getInstance();
    final saved =
        prefs.getInt(AppConstants.prefMorningReminderTime);
    if (saved == null) return [8, 0];
    return [saved ~/ 60, saved % 60];
  }

  Future<List<int>> getSavedEveningTimeRaw() async {
    final prefs = await SharedPreferences.getInstance();
    final saved =
        prefs.getInt(AppConstants.prefEveningReminderTime);
    if (saved == null) return [20, 0];
    return [saved ~/ 60, saved % 60];
  }

  Future<void> cancelReminders() async {
    await _plugin.cancel(2);
    await _plugin.cancel(3);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(
        AppConstants.prefNotificationsEnabled, false);
  }

  Future<void> cancelAll() async {
    await _plugin.cancelAll();
  }
}
