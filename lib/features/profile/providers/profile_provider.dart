// lib/features/profile/providers/profile_provider.dart (UPDATED with notification integration)

import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:share_plus/share_plus.dart';
import '../../../core/database/dao/user_dao.dart';
import '../../../core/database/dao/walk_dao.dart';
import '../../../core/database/database_helper.dart';
import '../../../core/database/models/user_profile.dart';
import '../../../core/database/models/walk_session.dart';
import '../../../shared/services/notification_service.dart';
import '../../../shared/services/notification_scheduler.dart';
import '../../stats/providers/stats_provider.dart';

class ProfileState {
  final UserProfile? user;
  final bool morningEnabled;
  final int morningHour;
  final int morningMinute;
  final bool eveningEnabled;
  final AllTimeStats stats;
  final int currentStreak;
  final bool isLoading;
  final String? error;

  const ProfileState({
    this.user,
    this.morningEnabled = false,
    this.morningHour = 7,
    this.morningMinute = 0,
    this.eveningEnabled = false,
    required this.stats,
    this.currentStreak = 0,
    this.isLoading = false,
    this.error,
  });

  factory ProfileState.initial() => ProfileState(
    stats: AllTimeStats.empty(),
    isLoading: true,
  );

  ProfileState copyWith({
    UserProfile? user,
    bool? morningEnabled,
    int? morningHour,
    int? morningMinute,
    bool? eveningEnabled,
    AllTimeStats? stats,
    int? currentStreak,
    bool? isLoading,
    String? error,
    bool clearError = false,
  }) {
    return ProfileState(
      user: user ?? this.user,
      morningEnabled: morningEnabled ?? this.morningEnabled,
      morningHour: morningHour ?? this.morningHour,
      morningMinute: morningMinute ?? this.morningMinute,
      eveningEnabled: eveningEnabled ?? this.eveningEnabled,
      stats: stats ?? this.stats,
      currentStreak: currentStreak ?? this.currentStreak,
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : (error ?? this.error),
    );
  }

  String get formattedMorningTime {
    final hour = morningHour;
    final minute = morningMinute;
    final period = hour >= 12 ? 'PM' : 'AM';
    final displayHour = hour > 12 ? hour - 12 : (hour == 0 ? 12 : hour);
    return '$displayHour:${minute.toString().padLeft(2, '0')} $period';
  }

  String get memberSince {
    if (user == null) return '';
    final date = user!.createdAt;
    const months = [
      'January', 'February', 'March', 'April', 'May', 'June',
      'July', 'August', 'September', 'October', 'November', 'December'
    ];
    return '${months[date.month - 1]} ${date.year}';
  }

  String get initials {
    if (user == null || user!.name.isEmpty) return '?';
    final words = user!.name.trim().split(' ');
    if (words.length == 1) {
      return words[0][0].toUpperCase();
    }
    return '${words[0][0]}${words[words.length - 1][0]}'.toUpperCase();
  }
}

class ProfileNotifier extends StateNotifier<ProfileState> {
  ProfileNotifier() : super(ProfileState.initial()) {
    _loadProfile();
  }

  static const String _morningEnabledKey = 'morning_reminder_enabled';
  static const String _morningHourKey = 'morning_reminder_hour';
  static const String _morningMinuteKey = 'morning_reminder_minute';
  static const String _eveningEnabledKey = 'evening_summary_enabled';

  Future<void> _loadProfile() async {
    state = state.copyWith(isLoading: true, clearError: true);

    try {
      final user = await UserDao.getUser();
      final prefs = await SharedPreferences.getInstance();

      final morningEnabled = prefs.getBool(_morningEnabledKey) ?? false;
      final morningHour = prefs.getInt(_morningHourKey) ?? 7;
      final morningMinute = prefs.getInt(_morningMinuteKey) ?? 0;
      final eveningEnabled = prefs.getBool(_eveningEnabledKey) ?? false;

      AllTimeStats stats = AllTimeStats.empty();
      int currentStreak = 0;

      if (user?.id != null) {
        final allSessions = await WalkDao.getAllCompletedSessions(user!.id!);
        final aggregated = await WalkDao.getAggregatedStats(user.id!);

        final totalKm = (aggregated['totalDistanceM'] as double) / 1000;
        final totalKcal = aggregated['totalCalories'] as double;
        final totalHours = (aggregated['totalDurationS'] as double) / 3600;
        final totalSessions = aggregated['totalSessions'] as int;
        final longestWalkM = aggregated['longestWalkM'] as double;
        final fastestSpeedKmh = aggregated['fastestSpeedKmh'] as double;
        final maxCalories = aggregated['maxCaloriesSession'] as double;
        final bestStreak = aggregated['bestStreakDays'] as int;

        stats = AllTimeStats(
          totalKm: totalKm,
          totalKcal: totalKcal,
          totalHours: totalHours,
          totalSessions: totalSessions,
          longestWalkM: longestWalkM,
          fastestSpeedKmh: fastestSpeedKmh,
          maxCalories: maxCalories,
          bestStreak: bestStreak,
          last84DaysKm: List.filled(84, 0),
        );

        currentStreak = _calculateCurrentStreak(allSessions);
      }

      state = state.copyWith(
        user: user,
        morningEnabled: morningEnabled,
        morningHour: morningHour,
        morningMinute: morningMinute,
        eveningEnabled: eveningEnabled,
        stats: stats,
        currentStreak: currentStreak,
        isLoading: false,
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: 'Failed to load profile.',
      );
    }
  }

  int _calculateCurrentStreak(List<WalkSession> sessions) {
    if (sessions.isEmpty) return 0;

    final Set<String> walkDates = {};
    for (final session in sessions) {
      final date = DateTime(
        session.startTime.year,
        session.startTime.month,
        session.startTime.day,
      );
      walkDates.add('${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}');
    }

    final sortedDates = walkDates.toList()..sort((a, b) => b.compareTo(a));
    if (sortedDates.isEmpty) return 0;

    final today = DateTime.now();
    final todayStr = '${today.year}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}';

    final yesterday = today.subtract(const Duration(days: 1));
    final yesterdayStr = '${yesterday.year}-${yesterday.month.toString().padLeft(2, '0')}-${yesterday.day.toString().padLeft(2, '0')}';

    if (sortedDates.first != todayStr && sortedDates.first != yesterdayStr) {
      return 0;
    }

    int streak = 0;
    DateTime checkDate = sortedDates.first == todayStr ? today : yesterday;

    for (final dateStr in sortedDates) {
      final checkStr = '${checkDate.year}-${checkDate.month.toString().padLeft(2, '0')}-${checkDate.day.toString().padLeft(2, '0')}';

      if (dateStr == checkStr) {
        streak++;
        checkDate = checkDate.subtract(const Duration(days: 1));
      } else if (dateStr.compareTo(checkStr) < 0) {
        break;
      }
    }

    return streak;
  }

  Future<void> updateGoal(double km) async {
    if (state.user?.id == null) return;

    try {
      await UserDao.updateGoal(state.user!.id!, km);
      final updatedUser = state.user!.copyWith(dailyGoalKm: km);
      state = state.copyWith(user: updatedUser);

      // Reschedule notifications with new goal
      await NotificationScheduler.rescheduleAll();
    } catch (e) {
      state = state.copyWith(error: 'Failed to update goal.');
    }
  }

  Future<void> updateProfile(UserProfile updatedProfile) async {
    try {
      await UserDao.updateProfile(updatedProfile);
      state = state.copyWith(user: updatedProfile);
    } catch (e) {
      state = state.copyWith(error: 'Failed to update profile.');
    }
  }

  Future<void> setMorningReminder(bool enabled, int hour, int minute) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_morningEnabledKey, enabled);
      await prefs.setInt(_morningHourKey, hour);
      await prefs.setInt(_morningMinuteKey, minute);

      state = state.copyWith(
        morningEnabled: enabled,
        morningHour: hour,
        morningMinute: minute,
      );

      if (enabled) {
        await NotificationService.scheduleMorningReminder(hour, minute);
      } else {
        await NotificationService.cancelMorningReminder();
      }
    } catch (e) {
      state = state.copyWith(error: 'Failed to update reminder.');
    }
  }

  Future<void> setEveningReminder(bool enabled) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_eveningEnabledKey, enabled);

      state = state.copyWith(eveningEnabled: enabled);

      if (enabled && state.user?.id != null) {
        final todayStats = await WalkDao.getTodayStats(state.user!.id!);
        await NotificationService.scheduleEveningSummary(todayStats);
      } else {
        await NotificationService.cancelEveningSummary();
      }
    } catch (e) {
      state = state.copyWith(error: 'Failed to update reminder.');
    }
  }

  Future<void> exportCsv() async {
    if (state.user?.id == null) return;

    try {
      final sessions = await WalkDao.getAllCompletedSessions(state.user!.id!);

      if (sessions.isEmpty) {
        state = state.copyWith(error: 'No walks to export.');
        return;
      }

      final buffer = StringBuffer();
      buffer.writeln('date,start_time,end_time,distance_km,duration_s,calories_kcal,avg_speed_kmh');

      for (final session in sessions) {
        final date = '${session.startTime.year}-${session.startTime.month.toString().padLeft(2, '0')}-${session.startTime.day.toString().padLeft(2, '0')}';
        final startTime = '${session.startTime.hour.toString().padLeft(2, '0')}:${session.startTime.minute.toString().padLeft(2, '0')}:${session.startTime.second.toString().padLeft(2, '0')}';
        final endTime = session.endTime != null
            ? '${session.endTime!.hour.toString().padLeft(2, '0')}:${session.endTime!.minute.toString().padLeft(2, '0')}:${session.endTime!.second.toString().padLeft(2, '0')}'
            : '';
        final distanceKm = (session.distanceM / 1000).toStringAsFixed(3);
        final durationS = session.durationS.toString();
        final caloriesKcal = session.caloriesKcal.toStringAsFixed(1);
        final avgSpeedKmh = session.avgSpeedKmh.toStringAsFixed(2);

        buffer.writeln('$date,$startTime,$endTime,$distanceKm,$durationS,$caloriesKcal,$avgSpeedKmh');
      }

      final csvBytes = utf8.encode(buffer.toString());
      final xFile = XFile.fromData(
        csvBytes,
        mimeType: 'text/csv',
        name: 'walkmate_walks.csv',
      );

      await Share.shareXFiles(
        [xFile],
        subject: 'WalkMate Walks Export',
      );
    } catch (e) {
      state = state.copyWith(error: 'Failed to export walks.');
    }
  }

  Future<void> clearAllData() async {
    try {
      // Cancel all notifications
      await NotificationService.cancelAll();

      await DatabaseHelper.close();

      final prefs = await SharedPreferences.getInstance();
      await prefs.clear();

      // Force database recreation
      await DatabaseHelper.database;
    } catch (e) {
      state = state.copyWith(error: 'Failed to clear data.');
    }
  }

  Future<void> refresh() async {
    await _loadProfile();
  }
}

final profileProvider =
StateNotifierProvider<ProfileNotifier, ProfileState>((ref) {
  return ProfileNotifier();
});