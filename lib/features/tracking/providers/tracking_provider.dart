// lib/features/tracking/providers/tracking_provider.dart (UPDATED with achievements)

import 'dart:async';
import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../../../core/database/dao/user_dao.dart';
import '../../../core/database/dao/walk_dao.dart';
import '../../../core/database/models/user_profile.dart';
import '../../../core/database/models/walk_session.dart';
import '../../../core/utils/calorie_utils.dart';
import '../../../core/utils/format_utils.dart';
import '../../../shared/services/background_service.dart';
import '../../../shared/services/gps_service.dart';
import '../../../shared/services/notification_scheduler.dart';
import '../../achievements/services/achievement_service.dart';
import '../services/milestone_service.dart';

class TrackingState {
  final String sessionId;
  final double distanceM;
  final int durationSeconds;
  final double kcal;
  final double speedKmh;
  final double elevationM;
  final double maxSpeedKmh;
  final bool isPaused;
  final bool isComplete;
  final bool isActive;
  final List<TrackingPoint> routePoints;
  final String? error;
  final MilestoneEvent? currentMilestone;
  final List<Achievement> newAchievements;

  const TrackingState({
    this.sessionId = '',
    this.distanceM = 0,
    this.durationSeconds = 0,
    this.kcal = 0,
    this.speedKmh = 0,
    this.elevationM = 0,
    this.maxSpeedKmh = 0,
    this.isPaused = false,
    this.isComplete = false,
    this.isActive = false,
    this.routePoints = const [],
    this.error,
    this.currentMilestone,
    this.newAchievements = const [],
  });

  factory TrackingState.initial() => const TrackingState();

  TrackingState copyWith({
    String? sessionId,
    double? distanceM,
    int? durationSeconds,
    double? kcal,
    double? speedKmh,
    double? elevationM,
    double? maxSpeedKmh,
    bool? isPaused,
    bool? isComplete,
    bool? isActive,
    List<TrackingPoint>? routePoints,
    String? error,
    MilestoneEvent? currentMilestone,
    List<Achievement>? newAchievements,
    bool clearMilestone = false,
    bool clearError = false,
    bool clearAchievements = false,
  }) {
    return TrackingState(
      sessionId: sessionId ?? this.sessionId,
      distanceM: distanceM ?? this.distanceM,
      durationSeconds: durationSeconds ?? this.durationSeconds,
      kcal: kcal ?? this.kcal,
      speedKmh: speedKmh ?? this.speedKmh,
      elevationM: elevationM ?? this.elevationM,
      maxSpeedKmh: maxSpeedKmh ?? this.maxSpeedKmh,
      isPaused: isPaused ?? this.isPaused,
      isComplete: isComplete ?? this.isComplete,
      isActive: isActive ?? this.isActive,
      routePoints: routePoints ?? this.routePoints,
      error: clearError ? null : (error ?? this.error),
      currentMilestone: clearMilestone ? null : (currentMilestone ?? this.currentMilestone),
      newAchievements: clearAchievements ? const [] : (newAchievements ?? this.newAchievements),
    );
  }

  double get distanceKm => distanceM / 1000;

  double get avgSpeedKmh {
    if (durationSeconds <= 0) return 0;
    return (distanceM / 1000) / (durationSeconds / 3600);
  }
}

class TrackingNotifier extends StateNotifier<TrackingState> {
  TrackingNotifier() : super(TrackingState.initial());

  final GpsService _gps = GpsService();
  final MilestoneService _milestoneService = MilestoneService();
  Timer? _durationTimer;
  StreamSubscription<TrackingUpdate>? _gpsSub;
  Timer? _checkpointTimer;
  UserProfile? _currentUser;

  bool get isActive => state.isActive;

  // FULL PRODUCTION VERSION (FIXED)

  Future<void> startWalk(UserProfile user) async {
    if (state.isActive) return; // ✅ prevent duplicate start

    _currentUser = user;

    if (user.id == null) {
      state = state.copyWith(error: 'User not initialized properly');
      return;
    }

    final sessionId = const Uuid().v4();

    _milestoneService.reset();
    _milestoneService.setDailyGoal(user.dailyGoalKm);

    state = TrackingState(
      sessionId: sessionId,
      isActive: true,
      isPaused: false,
      isComplete: false,
    );

    try {
      await BackgroundService.startService(); // ✅ safe start
    } catch (e) {
      state = state.copyWith(error: 'Background service failed: $e');
    }

    _gpsSub = _gps.startTracking().listen(
          (update) {
        if (update.error != null) {
          state = state.copyWith(error: update.error);
          return;
        }

        final kcal = CalorieUtils.calculateKcal(
          speedKmh: update.smoothedSpeedKmh,
          weightKg: user.weightKg,
          durationSeconds: state.durationSeconds,
          elevationGainM: update.elevationGainM,
        );

        final newMaxSpeed = update.speedKmh > state.maxSpeedKmh
            ? update.speedKmh
            : state.maxSpeedKmh;

        final milestone = _milestoneService.checkMilestone(update.distanceM);

        state = state.copyWith(
          distanceM: update.distanceM,
          speedKmh: update.smoothedSpeedKmh,
          elevationM: update.elevationGainM,
          maxSpeedKmh: newMaxSpeed,
          kcal: kcal,
          isPaused: update.isPaused,
          routePoints: update.points,
          currentMilestone: milestone,
          clearError: true,
        );

        BackgroundService.updateNotification(
          distanceKm: state.distanceKm,
          duration: FormatUtils.formatDuration(state.durationSeconds),
          kcal: state.kcal,
        );
      },
      onError: (error) {
        state = state.copyWith(error: 'GPS tracking error: $error');
      },
    );

    _durationTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!state.isPaused && state.isActive) {
        final newDuration = state.durationSeconds + 1;

        final kcal = CalorieUtils.calculateKcal(
          speedKmh: state.speedKmh,
          weightKg: user.weightKg,
          durationSeconds: newDuration,
          elevationGainM: state.elevationM,
        );

        state = state.copyWith(
          durationSeconds: newDuration,
          kcal: kcal,
        );
      }
    });

    _checkpointTimer = Timer.periodic(const Duration(seconds: 30), (_) async {
      if (state.isActive && state.distanceM > 0) {
        final session = _buildSession(isComplete: false);
        await WalkDao.insertSession(session);
      }
    });
  }

  void pauseWalk() {
    if (state.isActive) {
      state = state.copyWith(isPaused: true);
    }
  }

  void resumeWalk() {
    if (state.isActive) {
      state = state.copyWith(isPaused: false);
    }
  }

  void clearMilestone() {
    state = state.copyWith(clearMilestone: true);
  }

  void clearAchievements() {
    state = state.copyWith(clearAchievements: true);
  }

  Future<WalkSession> stopWalk() async {
    _durationTimer?.cancel();
    _durationTimer = null;

    _gpsSub?.cancel();
    _gpsSub = null;

    _checkpointTimer?.cancel();
    _checkpointTimer = null;

    await BackgroundService.stopService();
    _gps.stopTracking();

    final session = _buildSession(
      isComplete: true,
      endTime: DateTime.now(),
    );

    await WalkDao.insertSession(session);

    // Check for achievements
    List<Achievement> newlyUnlocked = [];
    if (_currentUser != null) {
      final allSessions = await WalkDao.getAllCompletedSessions(_currentUser!.id!);
      newlyUnlocked = await AchievementService.checkAndUnlock(
        session: session,
        allSessions: allSessions,
      );

      // Handle goal notification
      final todayStats = await WalkDao.getTodayStats(_currentUser!.id!);
      await NotificationScheduler.onWalkCompleted(
        distanceM: session.distanceM,
        dailyGoalKm: _currentUser!.dailyGoalKm,
        todayTotalDistanceM: todayStats['distanceM'] ?? 0,
      );
    }

    state = state.copyWith(
      isComplete: true,
      isActive: false,
      newAchievements: newlyUnlocked,
    );

    return session;
  }

  WalkSession _buildSession({
    required bool isComplete,
    DateTime? endTime,
  }) {
    final avgSpeed = state.durationSeconds > 0
        ? (state.distanceM / 1000) / (state.durationSeconds / 3600)
        : 0.0;

    return WalkSession(
      id: state.sessionId,
      userId: _currentUser?.id ?? 1,
      startTime: DateTime.now().subtract(Duration(seconds: state.durationSeconds)),
      endTime: endTime,
      distanceM: state.distanceM,
      durationS: state.durationSeconds,
      caloriesKcal: state.kcal,
      avgSpeedKmh: avgSpeed,
      maxSpeedKmh: state.maxSpeedKmh,
      elevationGainM: state.elevationM,
      routePoints: jsonEncode(_gps.routeJson),
      isComplete: isComplete,
    );
  }

  void reset() {
    _durationTimer?.cancel();
    _gpsSub?.cancel();
    _checkpointTimer?.cancel();
    _gps.dispose();
    _milestoneService.reset();
    state = TrackingState.initial();
  }

  @override
  void dispose() {
    _durationTimer?.cancel();
    _gpsSub?.cancel();
    _checkpointTimer?.cancel();
    _gps.dispose();
    super.dispose();
  }
}

final trackingProvider =
StateNotifierProvider<TrackingNotifier, TrackingState>((ref) {
  return TrackingNotifier();
});

final isTrackingActiveProvider = Provider<bool>((ref) {
  return ref.watch(trackingProvider).isActive;
});