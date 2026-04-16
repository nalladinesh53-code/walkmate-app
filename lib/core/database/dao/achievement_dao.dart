import '../database_helper.dart';

class AchievementDao {
  AchievementDao._();

  static const String _tableName = 'achievements';

  static Future<void> insertAchievement(String id, String? sessionId) async {
    final db = await DatabaseHelper.database;
    await db.insert(
      _tableName,
      {
        'id': id,
        'unlocked_at': DateTime.now().toIso8601String(),
        'session_id': sessionId,
      },
    );
  }

  static Future<List<String>> getUnlockedIds() async {
    final db = await DatabaseHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      _tableName,
      columns: ['id'],
    );

    return maps.map((map) => map['id'] as String).toList();
  }

  static Future<bool> isUnlocked(String id) async {
    final db = await DatabaseHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      _tableName,
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );

    return maps.isNotEmpty;
  }
}