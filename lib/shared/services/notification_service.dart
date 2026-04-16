// lib/shared/services/notification_service.dart

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

class NotificationService {
  NotificationService._();

  static const int kMorningId = 1001;
  static const int kEveningId = 1002;
  static const int kStreakRiskId = 1003;
  static const int kGoalAchievedId = 1004;
  static const int kWeeklyRecapId = 1005;
  static const int kMilestoneId = 1006;

  static final FlutterLocalNotificationsPlugin _plugin =
  FlutterLocalNotificationsPlugin();

  static bool _initialized = false;

  static Future<void> initialize() async {
    if (_initialized) return;

    const androidInitSettings = AndroidInitializationSettings('@mipmap/ic_launcher');

    const iosInitSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    const initSettings = InitializationSettings(
      android: androidInitSettings,
      iOS: iosInitSettings,
    );

    await _plugin.initialize(
      initSettings,
      onDidReceiveNotificationResponse: _onNotificationResponse,
    );

    final androidPlugin =
    _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();

    if (androidPlugin != null) {
      await androidPlugin.requestNotificationsPermission();

      const channel = AndroidNotificationChannel(
        'walkmate_main',
        'WalkMate',
        description: 'WalkMate notifications for reminders and achievements',
        importance: Importance.max,
        enableVibration: true,
        playSound: true,
      );

      await androidPlugin.createNotificationChannel(channel);
    }

    _initialized = true;
  }

  static void _onNotificationResponse(NotificationResponse response) {
    // Handle notification tap - can navigate to specific screens
    // This will be expanded if needed
  }

  static NotificationDetails get _details => const NotificationDetails(
    android: AndroidNotificationDetails(
      'walkmate_main',
      'WalkMate',
      channelDescription: 'WalkMate notifications for reminders and achievements',
      importance: Importance.max,
      priority: Priority.high,
      icon: '@mipmap/ic_launcher',
      enableVibration: true,
      playSound: true,
    ),
    iOS: DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    ),
  );

  static Future<void> scheduleMorningReminder(int hour, int minute) async {
    await _plugin.cancel(kMorningId);

    await _plugin.zonedSchedule(
      kMorningId,
      'Good morning! Time for your walk 🚶',
      'Start walking to keep your streak alive',
      _nextInstanceOfTime(hour, minute),
      _details,
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
      UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }

  static Future<void> cancelMorningReminder() async {
    await _plugin.cancel(kMorningId);
  }

  static Future<void> scheduleEveningSummary(Map<String, double> todayStats) async {
    final distanceM = todayStats['distanceM'] ?? 0;
    if (distanceM == 0) {
      await _plugin.cancel(kEveningId);
      return;
    }

    await _plugin.cancel(kEveningId);

    final distanceKm = distanceM / 1000;
    final caloriesKcal = todayStats['caloriesKcal'] ?? 0;

    final body =
        'You walked ${distanceKm.toStringAsFixed(2)} km and burned ${caloriesKcal.toStringAsFixed(0)} kcal today!';

    await _plugin.zonedSchedule(
      kEveningId,
      'Today\'s summary 🌙',
      body,
      _nextInstanceOfTime(20, 0),
      _details,
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
      UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }

  static Future<void> cancelEveningSummary() async {
    await _plugin.cancel(kEveningId);
  }

  static Future<void> showStreakAtRisk(int streakDays) async {
    await _plugin.cancel(kStreakRiskId);

    await _plugin.zonedSchedule(
      kStreakRiskId,
      'Your $streakDays-day streak is at risk! 🔥',
      'Walk just 500m to keep it alive',
      _nextInstanceOfTime(21, 0),
      _details,
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
      UILocalNotificationDateInterpretation.absoluteTime,
    );
  }

  static Future<void> cancelStreakAtRisk() async {
    await _plugin.cancel(kStreakRiskId);
  }

  static Future<void> showGoalAchieved(double km) async {
    await _plugin.show(
      kGoalAchievedId,
      'Goal achieved! 🎉',
      'You walked ${km.toStringAsFixed(1)} km today — goal smashed!',
      _details,
    );
  }

  static Future<void> showMilestone(String label) async {
    await _plugin.show(
      kMilestoneId,
      'Milestone reached! 📍',
      label,
      _details,
    );
  }

  static Future<void> scheduleWeeklyRecap() async {
    await _plugin.cancel(kWeeklyRecapId);

    await _plugin.zonedSchedule(
      kWeeklyRecapId,
      'Your weekly recap 📊',
      'See how many km you walked this week!',
      _nextSunday1900(),
      _details,
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
      UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
    );
  }

  static Future<void> cancelWeeklyRecap() async {
    await _plugin.cancel(kWeeklyRecapId);
  }

  static Future<void> cancelAll() async {
    await _plugin.cancelAll();
  }

  static Future<List<PendingNotificationRequest>> getPendingNotifications() async {
    return await _plugin.pendingNotificationRequests();
  }

  static tz.TZDateTime _nextInstanceOfTime(int hour, int minute) {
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

  static tz.TZDateTime _nextSunday1900() {
    final now = tz.TZDateTime.now(tz.local);
    var scheduled = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      19,
      0,
    );

    // Find next Sunday
    // DateTime.weekday: Monday = 1, Sunday = 7
    int daysUntilSunday = DateTime.sunday - now.weekday;
    if (daysUntilSunday < 0) {
      daysUntilSunday += 7;
    } else if (daysUntilSunday == 0 && scheduled.isBefore(now)) {
      // It's Sunday but past 19:00, schedule for next Sunday
      daysUntilSunday = 7;
    }

    scheduled = scheduled.add(Duration(days: daysUntilSunday));

    return scheduled;
  }
}