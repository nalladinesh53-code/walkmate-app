// lib/shared/services/notification_scheduler.dart

import 'package:shared_preferences/shared_preferences.dart';
import '../../core/database/dao/user_dao.dart';
import '../../core/database/dao/walk_dao.dart';
import '../../core/database/models/walk_session.dart';
import 'notification_service.dart';

class NotificationScheduler {
  NotificationScheduler._();

  static const String _morningEnabledKey = 'morning_reminder_enabled';
  static const String _morningHourKey = 'morning_reminder_hour';
  static const String _morningMinuteKey = 'morning_reminder_minute';
  static const String _eveningEnabledKey = 'evening_summary_enabled';

  static Future<void> runOnAppLaunch() async {
    try {
      final user = await UserDao.getUser();
      if (user == null || user.id == null) {
        return;
      }

      final sessions = await WalkDao.getAllCompletedSessions(user.id!);
      final streak = _calculateCurrentStreak(sessions);
      final todayStats = await WalkDao.getTodayStats(user.id!);
      final prefs = await SharedPreferences.getInstance();

      // Schedule morning reminder if enabled
      final morningEnabled = prefs.getBool(_morningEnabledKey) ?? false;
      if (morningEnabled) {
        final morningHour = prefs.getInt(_morningHourKey) ?? 7;
        final morningMinute = prefs.getInt(_morningMinuteKey) ?? 0;
        await NotificationService.scheduleMorningReminder(morningHour, morningMinute);
      } else {
        await NotificationService.cancelMorningReminder();
      }

      // Always schedule weekly recap
      await NotificationService.scheduleWeeklyRecap();

      // Show streak at risk notification if no walk today but has active streak
      final todayDistanceM = todayStats['distanceM'] ?? 0;
      if (todayDistanceM == 0 && streak > 0) {
        await NotificationService.showStreakAtRisk(streak);
      } else {
        await NotificationService.cancelStreakAtRisk();
      }

      // Schedule evening summary if enabled
      final eveningEnabled = prefs.getBool(_eveningEnabledKey) ?? false;
      if (eveningEnabled) {
        await NotificationService.scheduleEveningSummary(todayStats);
      } else {
        await NotificationService.cancelEveningSummary();
      }
    } catch (e) {
      // Silently fail - notifications are not critical
    }
  }

  static Future<void> onWalkCompleted({
    required double distanceM,
    required double dailyGoalKm,
    required double todayTotalDistanceM,
  }) async {
    try {
      // Check if daily goal was just achieved
      final previousTotal = todayTotalDistanceM - distanceM;
      final goalM = dailyGoalKm * 1000;

      if (previousTotal < goalM && todayTotalDistanceM >= goalM) {
        await NotificationService.showGoalAchieved(todayTotalDistanceM / 1000);
      }

      // Cancel streak at risk since user walked today
      await NotificationService.cancelStreakAtRisk();

      // Update evening summary with new stats
      final user = await UserDao.getUser();
      if (user?.id != null) {
        final todayStats = await WalkDao.getTodayStats(user!.id!);
        final prefs = await SharedPreferences.getInstance();
        final eveningEnabled = prefs.getBool(_eveningEnabledKey) ?? false;
        if (eveningEnabled) {
          await NotificationService.scheduleEveningSummary(todayStats);
        }
      }
    } catch (e) {
      // Silently fail
    }
  }

  static Future<void> onMilestoneReached(String label) async {
    try {
      await NotificationService.showMilestone(label);
    } catch (e) {
      // Silently fail
    }
  }

  static Future<void> rescheduleAll() async {
    await runOnAppLaunch();
  }

  static int _calculateCurrentStreak(List<WalkSession> sessions) {
    if (sessions.isEmpty) return 0;

    final Set<String> walkDates = {};
    for (final session in sessions) {
      final date = DateTime(
        session.startTime.year,
        session.startTime.month,
        session.startTime.day,
      );
      walkDates.add(
          '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}');
    }

    final sortedDates = walkDates.toList()..sort((a, b) => b.compareTo(a));
    if (sortedDates.isEmpty) return 0;

    final today = DateTime.now();
    final todayStr =
        '${today.year}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}';

    final yesterday = today.subtract(const Duration(days: 1));
    final yesterdayStr =
        '${yesterday.year}-${yesterday.month.toString().padLeft(2, '0')}-${yesterday.day.toString().padLeft(2, '0')}';

    if (sortedDates.first != todayStr && sortedDates.first != yesterdayStr) {
      return 0;
    }

    int streak = 0;
    DateTime checkDate = sortedDates.first == todayStr ? today : yesterday;

    for (final dateStr in sortedDates) {
      final checkStr =
          '${checkDate.year}-${checkDate.month.toString().padLeft(2, '0')}-${checkDate.day.toString().padLeft(2, '0')}';

      if (dateStr == checkStr) {
        streak++;
        checkDate = checkDate.subtract(const Duration(days: 1));
      } else if (dateStr.compareTo(checkStr) < 0) {
        break;
      }
    }

    return streak;
  }
}