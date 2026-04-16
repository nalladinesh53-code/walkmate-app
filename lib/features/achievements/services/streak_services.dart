// lib/features/achievements/services/streak_service.dart

import 'package:flutter/material.dart';
import '../../../core/database/models/walk_session.dart';

class StreakService {
  StreakService._();

  static int calculateCurrentStreak(List<WalkSession> sessions) {
    if (sessions.isEmpty) return 0;

    final completedSessions = sessions.where((s) => s.isComplete).toList();
    if (completedSessions.isEmpty) return 0;

    // Get unique dates (date only, no time)
    final Set<DateTime> dateSet = {};
    for (final session in completedSessions) {
      dateSet.add(DateUtils.dateOnly(session.startTime));
    }

    final dates = dateSet.toList()..sort((a, b) => b.compareTo(a));

    if (dates.isEmpty) return 0;

    final today = DateUtils.dateOnly(DateTime.now());
    final yesterday = today.subtract(const Duration(days: 1));

    // Streak must start from today or yesterday
    if (dates[0] != today && dates[0] != yesterday) {
      return 0;
    }

    int streak = 1;

    for (int i = 1; i < dates.length; i++) {
      final expected = dates[i - 1].subtract(const Duration(days: 1));
      if (dates[i] == expected) {
        streak++;
      } else {
        break;
      }
    }

    return streak;
  }

  static bool walkedToday(List<WalkSession> sessions) {
    final today = DateUtils.dateOnly(DateTime.now());
    return sessions.any((s) =>
    s.isComplete && DateUtils.dateOnly(s.startTime) == today
    );
  }

  static int calculateBestStreak(List<WalkSession> sessions) {
    if (sessions.isEmpty) return 0;

    final completedSessions = sessions.where((s) => s.isComplete).toList();
    if (completedSessions.isEmpty) return 0;

    final Set<DateTime> dateSet = {};
    for (final session in completedSessions) {
      dateSet.add(DateUtils.dateOnly(session.startTime));
    }

    final dates = dateSet.toList()..sort();

    if (dates.isEmpty) return 0;

    int bestStreak = 1;
    int currentStreak = 1;

    for (int i = 1; i < dates.length; i++) {
      final expected = dates[i - 1].add(const Duration(days: 1));
      if (dates[i] == expected) {
        currentStreak++;
        if (currentStreak > bestStreak) {
          bestStreak = currentStreak;
        }
      } else {
        currentStreak = 1;
      }
    }

    return bestStreak;
  }
}