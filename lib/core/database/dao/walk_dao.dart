import 'package:sqflite/sqflite.dart';
import '../database_helper.dart';
import '../models/walk_session.dart';

class WalkDao {
  WalkDao._();

  static const String _tableName = 'walk_sessions';

  static Future<void> insertSession(WalkSession session) async {
    final db = await DatabaseHelper.database;
    await db.insert(
      _tableName,
      session.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  static Future<List<WalkSession>> getRecentSessions(int limit) async {
    final db = await DatabaseHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      _tableName,
      where: 'is_complete = ?',
      whereArgs: [1],
      orderBy: 'start_time DESC',
      limit: limit,
    );

    return maps.map((map) => WalkSession.fromMap(map)).toList();
  }

  static Future<List<WalkSession>> getSessionsByMonth(int year, int month) async {
    final db = await DatabaseHelper.database;
    final startDate = DateTime(year, month, 1);
    final endDate = DateTime(year, month + 1, 0, 23, 59, 59);

    final List<Map<String, dynamic>> maps = await db.query(
      _tableName,
      where: 'is_complete = ? AND start_time >= ? AND start_time <= ?',
      whereArgs: [
        1,
        startDate.toIso8601String(),
        endDate.toIso8601String(),
      ],
      orderBy: 'start_time DESC',
    );

    return maps.map((map) => WalkSession.fromMap(map)).toList();
  }

  static Future<void> deleteSession(String id) async {
    final db = await DatabaseHelper.database;
    await db.delete(
      _tableName,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  static Future<Map<String, double>> getTodayStats(int userId) async {
    final db = await DatabaseHelper.database;
    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);
    final todayEnd = todayStart.add(const Duration(days: 1));

    final List<Map<String, dynamic>> result = await db.rawQuery('''
      SELECT 
        COALESCE(SUM(distance_m), 0) as distanceM,
        COALESCE(SUM(duration_s), 0) as durationS,
        COALESCE(SUM(calories_kcal), 0) as caloriesKcal
      FROM $_tableName
      WHERE user_id = ? 
        AND is_complete = 1 
        AND start_time >= ? 
        AND start_time < ?
    ''', [userId, todayStart.toIso8601String(), todayEnd.toIso8601String()]);

    if (result.isEmpty) {
      return {
        'distanceM': 0.0,
        'durationS': 0.0,
        'caloriesKcal': 0.0,
      };
    }

    final row = result.first;
    return {
      'distanceM': (row['distanceM'] as num?)?.toDouble() ?? 0.0,
      'durationS': (row['durationS'] as num?)?.toDouble() ?? 0.0,
      'caloriesKcal': (row['caloriesKcal'] as num?)?.toDouble() ?? 0.0,
    };
  }

  static Future<Map<String, dynamic>> getAggregatedStats(int userId) async {
    final db = await DatabaseHelper.database;

    final List<Map<String, dynamic>> statsResult = await db.rawQuery('''
      SELECT 
        COALESCE(SUM(distance_m), 0) as totalDistanceM,
        COUNT(*) as totalSessions,
        COALESCE(SUM(calories_kcal), 0) as totalCalories,
        COALESCE(SUM(duration_s), 0) as totalDurationS,
        COALESCE(MAX(distance_m), 0) as longestWalkM,
        COALESCE(MAX(max_speed_kmh), 0) as fastestSpeedKmh,
        COALESCE(MAX(calories_kcal), 0) as maxCaloriesSession
      FROM $_tableName
      WHERE user_id = ? AND is_complete = 1
    ''', [userId]);

    final statsRow = statsResult.first;

    final sessions = await getAllCompletedSessions(userId);
    final bestStreakDays = _calculateBestStreak(sessions);

    return {
      'totalDistanceM': (statsRow['totalDistanceM'] as num?)?.toDouble() ?? 0.0,
      'totalSessions': (statsRow['totalSessions'] as num?)?.toInt() ?? 0,
      'totalCalories': (statsRow['totalCalories'] as num?)?.toDouble() ?? 0.0,
      'totalDurationS': (statsRow['totalDurationS'] as num?)?.toDouble() ?? 0.0,
      'longestWalkM': (statsRow['longestWalkM'] as num?)?.toDouble() ?? 0.0,
      'fastestSpeedKmh': (statsRow['fastestSpeedKmh'] as num?)?.toDouble() ?? 0.0,
      'maxCaloriesSession': (statsRow['maxCaloriesSession'] as num?)?.toDouble() ?? 0.0,
      'bestStreakDays': bestStreakDays,
    };
  }

  static Future<Map<int, double>> getMonthlyDistanceMap(
      int userId,
      int year,
      int month,
      ) async {
    final db = await DatabaseHelper.database;
    final startDate = DateTime(year, month, 1);
    final endDate = DateTime(year, month + 1, 0, 23, 59, 59);

    final List<Map<String, dynamic>> result = await db.rawQuery('''
      SELECT 
        CAST(strftime('%d', start_time) AS INTEGER) as day,
        SUM(distance_m) as totalDistance
      FROM $_tableName
      WHERE user_id = ? 
        AND is_complete = 1 
        AND start_time >= ? 
        AND start_time <= ?
      GROUP BY strftime('%d', start_time)
    ''', [userId, startDate.toIso8601String(), endDate.toIso8601String()]);

    final Map<int, double> distanceMap = {};
    for (final row in result) {
      final day = row['day'] as int;
      final distance = (row['totalDistance'] as num?)?.toDouble() ?? 0.0;
      distanceMap[day] = distance;
    }

    return distanceMap;
  }

  static Future<List<WalkSession>> getAllCompletedSessions(int userId) async {
    final db = await DatabaseHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      _tableName,
      where: 'user_id = ? AND is_complete = ?',
      whereArgs: [userId, 1],
      orderBy: 'start_time DESC',
    );

    return maps.map((map) => WalkSession.fromMap(map)).toList();
  }

  static int _calculateBestStreak(List<WalkSession> sessions) {
    if (sessions.isEmpty) return 0;

    final Set<String> walkDates = {};
    for (final session in sessions) {
      final date = DateTime(
        session.startTime.year,
        session.startTime.month,
        session.startTime.day,
      );
      walkDates.add(date.toIso8601String().split('T')[0]);
    }

    final sortedDates = walkDates.toList()..sort();
    if (sortedDates.isEmpty) return 0;

    int bestStreak = 1;
    int currentStreak = 1;

    for (int i = 1; i < sortedDates.length; i++) {
      final prevDate = DateTime.parse(sortedDates[i - 1]);
      final currDate = DateTime.parse(sortedDates[i]);
      final difference = currDate.difference(prevDate).inDays;

      if (difference == 1) {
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