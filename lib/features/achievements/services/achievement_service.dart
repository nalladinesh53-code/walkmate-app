// lib/features/achievements/services/achievement_service.dart

import 'package:flutter/material.dart';
import 'package:lucide_flutter/lucide_flutter.dart';
import '../../../core/database/dao/achievement_dao.dart';
import '../../../core/database/models/walk_session.dart';

import '../../home/providers/home_provider.dart' show StreakService;

class Achievement {
  final String id;
  final String name;
  final String description;
  final IconData icon;
  final DateTime? unlockedAt;

  const Achievement({
    required this.id,
    required this.name,
    required this.description,
    required this.icon,
    this.unlockedAt,
  });

  static Achievement fromId(String id, {DateTime? unlockedAt}) {
    switch (id) {
      case 'first_walk':
        return Achievement(
          id: id,
          name: 'First Steps',
          description: 'Complete your first walk',
          icon: LucideIcons.footprints,
          unlockedAt: unlockedAt,
        );
      case 'one_km_club':
        return Achievement(
          id: id,
          name: '1 KM Club',
          description: 'Walk 1 km in a single session',
          icon: LucideIcons.mapPin,
          unlockedAt: unlockedAt,
        );
      case 'five_km_hero':
        return Achievement(
          id: id,
          name: '5 KM Hero',
          description: 'Walk 5 km in a single session',
          icon: LucideIcons.award,
          unlockedAt: unlockedAt,
        );
      case 'ten_km_legend':
        return Achievement(
          id: id,
          name: '10 KM Legend',
          description: 'Walk 10 km in a single session',
          icon: LucideIcons.trophy,
          unlockedAt: unlockedAt,
        );
      case 'seven_day_streak':
        return Achievement(
          id: id,
          name: '7 Day Streak',
          description: 'Maintain a 7-day walking streak',
          icon: LucideIcons.flame,
          unlockedAt: unlockedAt,
        );
      case 'thirty_day_streak':
        return Achievement(
          id: id,
          name: '30 Day Streak',
          description: 'Maintain a 30-day walking streak',
          icon: LucideIcons.star,
          unlockedAt: unlockedAt,
        );
      case 'hundred_km_total':
        return Achievement(
          id: id,
          name: '100 KM Total',
          description: 'Walk 100 km in total lifetime distance',
          icon: LucideIcons.globe,
          unlockedAt: unlockedAt,
        );
      case 'early_bird':
        return Achievement(
          id: id,
          name: 'Early Bird',
          description: 'Start a walk before 7 AM',
          icon: LucideIcons.sunrise,
          unlockedAt: unlockedAt,
        );
      case 'night_walker':
        return Achievement(
          id: id,
          name: 'Night Walker',
          description: 'Start a walk after 9 PM',
          icon: LucideIcons.moon,
          unlockedAt: unlockedAt,
        );
      case 'speed_demon':
        return Achievement(
          id: id,
          name: 'Speed Demon',
          description: 'Walk at least 1 km at 8+ km/h average',
          icon: LucideIcons.zap,
          unlockedAt: unlockedAt,
        );
      default:
        return Achievement(
          id: id,
          name: 'Unknown',
          description: 'Unknown achievement',
          icon: LucideIcons.helpCircle,
          unlockedAt: unlockedAt,
        );
    }
  }

  static List<String> get allIds => [
    'first_walk',
    'one_km_club',
    'five_km_hero',
    'ten_km_legend',
    'seven_day_streak',
    'thirty_day_streak',
    'hundred_km_total',
    'early_bird',
    'night_walker',
    'speed_demon',
  ];

  static List<Achievement> get all => allIds.map((id) => fromId(id)).toList();
}

class AchievementService {
  AchievementService._();

  static Future<List<Achievement>> checkAndUnlock({
    required WalkSession session,
    required List<WalkSession> allSessions,
  }) async {
    final unlockedIds = await AchievementDao.getUnlockedIds();
    final newly = <Achievement>[];

    Future<void> tryUnlock(String id) async {
      if (unlockedIds.contains(id)) return;
      await AchievementDao.insertAchievement(id, session.id);
      newly.add(Achievement.fromId(id, unlockedAt: DateTime.now()));
    }

    // First walk - always true for any completed session
    await tryUnlock('first_walk');

    // Distance-based achievements
    if (session.distanceM >= 1000) {
      await tryUnlock('one_km_club');
    }
    if (session.distanceM >= 5000) {
      await tryUnlock('five_km_hero');
    }
    if (session.distanceM >= 10000) {
      await tryUnlock('ten_km_legend');
    }

    // Total distance achievement
    final totalKm = allSessions.fold<double>(
      0.0,
          (sum, s) => sum + s.distanceM,
    ) /
        1000;
    if (totalKm >= 100) {
      await tryUnlock('hundred_km_total');
    }

    // Time-based achievements
    if (session.startTime.hour < 7) {
      await tryUnlock('early_bird');
    }
    if (session.startTime.hour >= 21) {
      await tryUnlock('night_walker');
    }

    // Streak achievements
    final streak = StreakService.calculateCurrentStreak(allSessions);
    if (streak >= 7) {
      await tryUnlock('seven_day_streak');
    }
    if (streak >= 30) {
      await tryUnlock('thirty_day_streak');
    }

    // Speed demon: avg speed >= 8 km/h over at least 1 km
    if (session.distanceM >= 1000 && session.avgSpeedKmh >= 8) {
      await tryUnlock('speed_demon');
    }

    return newly;
  }

  static Future<List<Achievement>> getUnlockedAchievements() async {
    final unlockedIds = await AchievementDao.getUnlockedIds();
    return unlockedIds.map((id) => Achievement.fromId(id)).toList();
  }

  static Future<Map<String, DateTime?>> getUnlockDates() async {
    final db = await AchievementDao.getUnlockedIds();
    final Map<String, DateTime?> dates = {};
    // For now, return null dates since we don't store them in the simple DAO
    // This can be enhanced later
    for (final id in db) {
      dates[id] = null;
    }
    return dates;
  }
}