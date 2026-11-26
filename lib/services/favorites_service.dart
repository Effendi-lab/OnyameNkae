import 'package:sqflite/sqflite.dart';
import '../models/prayer.dart';
import 'database_service.dart';

/// Manages favorite prayers in a dedicated SQLite table.
class FavoritesService {
  final DatabaseService _db = DatabaseService();

  Future<Database> get _database => _db.database;

  /// Returns the set of all favorited prayer IDs.
  Future<Set<int>> getFavoriteIds() async {
    final db = await _database;
    final result = await db.query('favorites');
    return result.map((row) => row['prayer_id'] as int).toSet();
  }

  /// Returns full Prayer objects for all favorited prayers.
  Future<List<Prayer>> getFavoritePrayers() async {
    final db = await _database;
    final result = await db.rawQuery('''
      SELECT p.* FROM prayers p
      INNER JOIN favorites f ON p.id = f.prayer_id
      ORDER BY f.created_at DESC
    ''');
    return result.map((row) => Prayer.fromMap(row)).toList();
  }

  /// Toggles the favorite status for a prayer.
  Future<void> toggleFavorite(int prayerId) async {
    final db = await _database;
    final existing = await db.query(
      'favorites',
      where: 'prayer_id = ?',
      whereArgs: [prayerId],
    );
    if (existing.isNotEmpty) {
      await db.delete('favorites', where: 'prayer_id = ?', whereArgs: [prayerId]);
    } else {
      await db.insert('favorites', {
        'prayer_id': prayerId,
        'created_at': DateTime.now().toIso8601String(),
      });
    }
  }
}
