// lib/features/stats/providers/stats_provider.dart

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/database/dao/user_dao.dart';
import '../../../core/database/dao/walk_dao.dart';
import '../../../core/database/models/user_profile.dart';
import '../../../core/database/models/walk_session.dart';

class WeekStats {
  final List<double> dailyKm;
  final double totalKm;
  final double totalKcal;
  final int activeDays;
  final double avgDailyKm;
  final List<double> dailyKcal;
  final List<int> dailyDurationS;

  const WeekStats({
    required this.dailyKm,
    required this.totalKm,
    required this.totalKcal,
    required this.activeDays,
    required this.avgDailyKm,
    required this.dailyKcal,
    required this.dailyDurationS,
  });

  factory WeekStats.empty() => const WeekStats(
    dailyKm: [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0],
    totalKm: 0.0,
    totalKcal: 0.0,
    activeDays: 0,
    avgDailyKm: 0.0,
    dailyKcal: [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0],
    dailyDurationS: [0, 0, 0, 0, 0, 0, 0],
  );
}

class MonthStats {
  final List<double> dailyKm;
  final double totalKm;
  final double monthGoalKm;
  final String bestDay;
  final double bestDayKm;
  final String worstDay;
  final double worstDayKm;
  final int activeDays;
  final int daysInMonth;

  const MonthStats({
    required this.dailyKm,
    required this.totalKm,
    required this.monthGoalKm,
    required this.bestDay,
    required this.bestDayKm,
    required this.worstDay,
    required this.worstDayKm,
    required this.activeDays,
    required this.daysInMonth,
  });

  factory MonthStats.empty(int daysInMonth) => MonthStats(
    dailyKm: List<double>.filled(daysInMonth, 0.0),
    totalKm: 0.0,
    monthGoalKm: 0.0,
    bestDay: '-',
    bestDayKm: 0.0,
    worstDay: '-',
    worstDayKm: 0.0,
    activeDays: 0,
    daysInMonth: daysInMonth,
  );

  double get goalProgress =>
      monthGoalKm > 0 ? (totalKm / monthGoalKm).clamp(0.0, 1.0).toDouble() : 0.0;
}

class AllTimeStats {
  final double totalKm;
  final double totalKcal;
  final double totalHours;
  final int totalSessions;
  final double longestWalkM;
  final double fastestSpeedKmh;
  final double maxCalories;
  final int bestStreak;
  final List<double> last84DaysKm;
  final WalkSession? longestWalkSession;
  final WalkSession? fastestSpeedSession;
  final WalkSession? maxCaloriesSession;

  const AllTimeStats({
    required this.totalKm,
    required this.totalKcal,
    required this.totalHours,
    required this.totalSessions,
    required this.longestWalkM,
    required this.fastestSpeedKmh,
    required this.maxCalories,
    required this.bestStreak,
    required this.last84DaysKm,
    this.longestWalkSession,
    this.fastestSpeedSession,
    this.maxCaloriesSession,
  });

  factory AllTimeStats.empty() => AllTimeStats(
    totalKm: 0.0,
    totalKcal: 0.0,
    totalHours: 0.0,
    totalSessions: 0,
    longestWalkM: 0.0,
    fastestSpeedKmh: 0.0,
    maxCalories: 0.0,
    bestStreak: 0,
    last84DaysKm: List<double>.filled(84, 0.0),
  );
}

class StatsState {
  final UserProfile? user;
  final WeekStats weekStats;
  final MonthStats monthStats;
  final AllTimeStats allTimeStats;
  final bool isLoading;
  final String? error;

  const StatsState({
    this.user,
    required this.weekStats,
    required this.monthStats,
    required this.allTimeStats,
    this.isLoading = false,
    this.error,
  });

  factory StatsState.initial() {
    final now = DateTime.now();
    final daysInMonth = DateTime(now.year, now.month + 1, 0).day;
    return StatsState(
      weekStats: WeekStats.empty(),
      monthStats: MonthStats.empty(daysInMonth),
      allTimeStats: AllTimeStats.empty(),
      isLoading: true,
    );
  }

  StatsState copyWith({
    UserProfile? user,
    WeekStats? weekStats,
    MonthStats? monthStats,
    AllTimeStats? allTimeStats,
    bool? isLoading,
    String? error,
    bool clearError = false,
  }) {
    return StatsState(
      user: user ?? this.user,
      weekStats: weekStats ?? this.weekStats,
      monthStats: monthStats ?? this.monthStats,
      allTimeStats: allTimeStats ?? this.allTimeStats,
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class StatsNotifier extends StateNotifier<StatsState> {
  StatsNotifier() : super(StatsState.initial()) {
    _loadAllStats();
  }

  Future<void> _loadAllStats() async {
    state = state.copyWith(isLoading: true, clearError: true);

    try {
      final user = await UserDao.getUser();
      if (user?.id == null) {
        state = state.copyWith(isLoading: false);
        return;
      }

      final allSessions = await WalkDao.getAllCompletedSessions(user!.id!);

      final weekStats = _calculateWeekStats(allSessions, user);
      final monthStats = await _calculateMonthStats(user);
      final allTimeStats = await _calculateAllTimeStats(user, allSessions);

      state = state.copyWith(
        user: user,
        weekStats: weekStats,
        monthStats: monthStats,
        allTimeStats: allTimeStats,
        isLoading: false,
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: 'Failed to load statistics.',
      );
    }
  }

  WeekStats _calculateWeekStats(
      List<WalkSession> allSessions, UserProfile user) {
    final now = DateTime.now();
    final monday = now.subtract(Duration(days: now.weekday - 1));
    final weekStart = DateTime(monday.year, monday.month, monday.day);

    final dailyKm = List<double>.filled(7, 0.0);
    final dailyKcal = List<double>.filled(7, 0.0);
    final dailyDurationS = List<int>.filled(7, 0);

    for (final session in allSessions) {
      final sessionDate = DateTime(
        session.startTime.year,
        session.startTime.month,
        session.startTime.day,
      );

      if (sessionDate.isAfter(weekStart.subtract(const Duration(days: 1))) &&
          sessionDate.isBefore(weekStart.add(const Duration(days: 7)))) {
        final dayIndex = sessionDate.difference(weekStart).inDays;
        if (dayIndex >= 0 && dayIndex < 7) {
          dailyKm[dayIndex] += session.distanceM / 1000.0;
          dailyKcal[dayIndex] += session.caloriesKcal;
          dailyDurationS[dayIndex] += session.durationS;
        }
      }
    }

    final totalKm = dailyKm.fold<double>(0.0, (double sum, double km) => sum + km);
    final totalKcal = dailyKcal.fold<double>(0.0, (double sum, double kcal) => sum + kcal);
    final activeDays = dailyKm.where((double km) => km > 0).length;
    final double avgDailyKm = activeDays > 0 ? totalKm / activeDays.toDouble() : 0.0;

    return WeekStats(
      dailyKm: dailyKm,
      totalKm: totalKm,
      totalKcal: totalKcal,
      activeDays: activeDays,
      avgDailyKm: avgDailyKm,
      dailyKcal: dailyKcal,
      dailyDurationS: dailyDurationS,
    );
  }

  Future<MonthStats> _calculateMonthStats(UserProfile user) async {
    final now = DateTime.now();
    final daysInMonth = DateTime(now.year, now.month + 1, 0).day;

    final distanceMap = await WalkDao.getMonthlyDistanceMap(
      user.id!,
      now.year,
      now.month,
    );

    final dailyKm = List<double>.filled(daysInMonth, 0.0);
    for (final entry in distanceMap.entries) {
      if (entry.key >= 1 && entry.key <= daysInMonth) {
        dailyKm[entry.key - 1] = entry.value / 1000.0;
      }
    }

    final totalKm = dailyKm.fold<double>(0.0, (double sum, double km) => sum + km);
    final double monthGoalKm = user.dailyGoalKm * daysInMonth.toDouble();
    final activeDays = dailyKm.where((double km) => km > 0).length;

    String bestDay = '-';
    double bestDayKm = 0.0;
    String worstDay = '-';
    double worstDayKm = double.infinity;

    for (int i = 0; i < dailyKm.length; i++) {
      if (dailyKm[i] > bestDayKm) {
        bestDayKm = dailyKm[i];
        bestDay = '${i + 1}';
      }
      if (dailyKm[i] > 0 && dailyKm[i] < worstDayKm) {
        worstDayKm = dailyKm[i];
        worstDay = '${i + 1}';
      }
    }

    if (worstDayKm == double.infinity) {
      worstDayKm = 0.0;
      worstDay = '-';
    }

    return MonthStats(
      dailyKm: dailyKm,
      totalKm: totalKm,
      monthGoalKm: monthGoalKm,
      bestDay: bestDay,
      bestDayKm: bestDayKm,
      worstDay: worstDay,
      worstDayKm: worstDayKm,
      activeDays: activeDays,
      daysInMonth: daysInMonth,
    );
  }

  Future<AllTimeStats> _calculateAllTimeStats(
      UserProfile user,
      List<WalkSession> allSessions,
      ) async {
    final aggregated = await WalkDao.getAggregatedStats(user.id!);

    final double totalKm =
        (aggregated['totalDistanceM'] as num).toDouble() / 1000.0;
    final double totalKcal =
    (aggregated['totalCalories'] as num).toDouble();
    final double totalHours =
        (aggregated['totalDurationS'] as num).toDouble() / 3600.0;
    final int totalSessions =
    (aggregated['totalSessions'] as num).toInt();
    final double longestWalkM =
    (aggregated['longestWalkM'] as num).toDouble();
    final double fastestSpeedKmh =
    (aggregated['fastestSpeedKmh'] as num).toDouble();
    final double maxCalories =
    (aggregated['maxCaloriesSession'] as num).toDouble();
    final int bestStreak =
    (aggregated['bestStreakDays'] as num).toInt();

    final last84DaysKm = List<double>.filled(84, 0.0);
    final today = DateTime.now();

    for (final session in allSessions) {
      final sessionDate = DateTime(
        session.startTime.year,
        session.startTime.month,
        session.startTime.day,
      );
      final todayDate = DateTime(today.year, today.month, today.day);
      final daysAgo = todayDate.difference(sessionDate).inDays;

      if (daysAgo >= 0 && daysAgo < 84) {
        last84DaysKm[83 - daysAgo] += session.distanceM / 1000.0;
      }
    }

    WalkSession? longestWalkSession;
    WalkSession? fastestSpeedSession;
    WalkSession? maxCaloriesSession;

    for (final session in allSessions) {
      if (session.distanceM == longestWalkM && longestWalkSession == null) {
        longestWalkSession = session;
      }
      if (session.maxSpeedKmh == fastestSpeedKmh &&
          fastestSpeedSession == null) {
        fastestSpeedSession = session;
      }
      if (session.caloriesKcal == maxCalories &&
          maxCaloriesSession == null) {
        maxCaloriesSession = session;
      }
    }

    return AllTimeStats(
      totalKm: totalKm,
      totalKcal: totalKcal,
      totalHours: totalHours,
      totalSessions: totalSessions,
      longestWalkM: longestWalkM,
      fastestSpeedKmh: fastestSpeedKmh,
      maxCalories: maxCalories,
      bestStreak: bestStreak,
      last84DaysKm: last84DaysKm,
      longestWalkSession: longestWalkSession,
      fastestSpeedSession: fastestSpeedSession,
      maxCaloriesSession: maxCaloriesSession,
    );
  }

  Future<void> refresh() async {
    await _loadAllStats();
  }
}

final statsProvider =
StateNotifierProvider<StatsNotifier, StatsState>((ref) {
  return StatsNotifier();
});