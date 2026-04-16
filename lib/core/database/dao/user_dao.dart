import 'package:sqflite/sqflite.dart';
import '../database_helper.dart';
import '../models/user_profile.dart';

class UserDao {
  UserDao._();

  static const String _tableName = 'users';

  static Future<int> insertUser(UserProfile profile) async {
    final db = await DatabaseHelper.database;
    return await db.insert(
      _tableName,
      profile.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  static Future<UserProfile?> getUser() async {
    final db = await DatabaseHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      _tableName,
      limit: 1,
    );

    if (maps.isEmpty) {
      return null;
    }

    return UserProfile.fromMap(maps.first);
  }

  static Future<void> updateGoal(int userId, double goalKm) async {
    final db = await DatabaseHelper.database;
    await db.update(
      _tableName,
      {'daily_goal_km': goalKm},
      where: 'id = ?',
      whereArgs: [userId],
    );
  }

  static Future<void> updateWakeHour(int userId, int hour) async {
    final db = await DatabaseHelper.database;
    await db.update(
      _tableName,
      {'wake_hour': hour},
      where: 'id = ?',
      whereArgs: [userId],
    );
  }

  static Future<void> updateProfile(UserProfile profile) async {
    final db = await DatabaseHelper.database;
    await db.update(
      _tableName,
      profile.toMap(),
      where: 'id = ?',
      whereArgs: [profile.id],
    );
  }
}