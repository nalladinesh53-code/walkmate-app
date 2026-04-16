// lib/features/home/providers/home_provider.dart

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/database/dao/user_dao.dart';
import '../../../core/database/dao/walk_dao.dart';
import '../../../core/database/models/user_profile.dart';
import '../../../core/database/models/walk_session.dart';

class HomeState {
  final UserProfile? user;
  final Map<String, double> todayStats;
  final List<WalkSession> recentSessions;
  final int currentStreak;
  final bool isLoading;
  final String? error;

  const HomeState({
    this.user,
    this.todayStats = const {
      'distanceM': 0.0,
      'durationS': 0.0,
      'caloriesKcal': 0.0,
    },
    this.recentSessions = const [],
    this.currentStreak = 0,
    this.isLoading = true,
    this.error,
  });

  HomeState copyWith({
    UserProfile? user,
    Map<String, double>? todayStats,
    List<WalkSession>? recentSessions,
    int? currentStreak,
    bool? isLoading,
    String? error,
  }) {
    return HomeState(
      user: user ?? this.user,
      todayStats: todayStats ?? this.todayStats,
      recentSessions: recentSessions ?? this.recentSessions,
      currentStreak: currentStreak ?? this.currentStreak,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }

  double get todayDistanceM => todayStats['distanceM'] ?? 0.0;
  double get todayDurationS => todayStats['durationS'] ?? 0.0;
  double get todayCaloriesKcal => todayStats['caloriesKcal'] ?? 0.0;

  double get progressRatio {
    if (user == null || user!.dailyGoalKm <= 0) return 0.0;
    final goalM = user!.dailyGoalKm * 1000;
    return (todayDistanceM / goalM).clamp(0.0, 1.0);
  }
}

class HomeNotifier extends StateNotifier<HomeState> {
  HomeNotifier() : super(const HomeState()) {
    loadData();
  }

  Future<void> loadData() async {
    state = state.copyWith(isLoading: true, error: null);

    try {
      final results = await Future.wait([
        UserDao.getUser(),
        _loadTodayStats(),
        WalkDao.getRecentSessions(3),
        _calculateCurrentStreak(),
      ]);

      final user = results[0] as UserProfile?;
      final todayStats = results[1] as Map<String, double>;
      final recentSessions = results[2] as List<WalkSession>;
      final currentStreak = results[3] as int;

      state = state.copyWith(
        user: user,
        todayStats: todayStats,
        recentSessions: recentSessions,
        currentStreak: currentStreak,
        isLoading: false,
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: 'Failed to load data. Please try again.',
      );
    }
  }

  Future<Map<String, double>> _loadTodayStats() async {
    final user = await UserDao.getUser();
    if (user?.id == null) {
      return {
        'distanceM': 0.0,
        'durationS': 0.0,
        'caloriesKcal': 0.0,
      };
    }
    return await WalkDao.getTodayStats(user!.id!);
  }

  Future<int> _calculateCurrentStreak() async {
    final user = await UserDao.getUser();
    if (user?.id == null) return 0;

    final sessions = await WalkDao.getAllCompletedSessions(user!.id!);
    return StreakService.calculateCurrentStreak(sessions);
  }

  Future<void> refresh() async {
    await loadData();
  }
}

class StreakService {
  StreakService._();

  static int calculateCurrentStreak(List<WalkSession> sessions) {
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
}

final homeProvider = StateNotifierProvider<HomeNotifier, HomeState>((ref) {
  return HomeNotifier();
});