import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/prayer.dart';
import '../data/seed_data.dart';

/// Singleton service that manages the SQLite database for prayers.
class DatabaseService {
  static final DatabaseService _instance = DatabaseService._internal();
  factory DatabaseService() => _instance;
  DatabaseService._internal();

  static const int _dbVersion = 16;

  Database? _database;

  /// Returns the database instance, initializing it if needed.
  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    String dirPath;
    try {
      final documentsDir = await getApplicationDocumentsDirectory();
      dirPath = documentsDir.path;
    } catch (_) {
      // Fallback: use the current working directory.
      dirPath = '.';
    }
    final dbPath = join(dirPath, 'prayers.db');

    final db = await openDatabase(
      dbPath,
      version: _dbVersion,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE prayers (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            title TEXT NOT NULL,
            category TEXT NOT NULL,
            content TEXT NOT NULL,
            author TEXT,
            audiopath TEXT,
            language TEXT,
            number TEXT,
            introduction TEXT,
            instruction TEXT,
            prayer_name TEXT,
            dropcap INTEGER NOT NULL DEFAULT 1
          )
        ''');
        await db.execute('''
          CREATE TABLE favorites (
            prayer_id INTEGER PRIMARY KEY,
            created_at TEXT NOT NULL
          )
        ''');
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute('''
            CREATE TABLE IF NOT EXISTS favorites (
              prayer_id INTEGER PRIMARY KEY,
              created_at TEXT NOT NULL
            )
          ''');
        }
        // Versions 3–5 had broken language-migration logic that could corrupt
        // data on repeated upgrades.  seedDatabase() below now handles all seed
        // sync correctly on every startup — so past v3/v4/v5 upgrade steps have
        // been removed.
        if (oldVersion < 8) {
          await db.execute('ALTER TABLE prayers ADD COLUMN number TEXT');
        }
        if (oldVersion < 9) {
          await db.execute('ALTER TABLE prayers ADD COLUMN introduction TEXT');
        }
        if (oldVersion < 10) {
          await db.execute('ALTER TABLE prayers ADD COLUMN instruction TEXT');
        }
        if (oldVersion < 11) {
          await db.execute('ALTER TABLE prayers ADD COLUMN prayer_name TEXT');
        }
        if (oldVersion < 12) {
          await db.execute(
            'ALTER TABLE prayers ADD COLUMN dropcap INTEGER NOT NULL DEFAULT 1',
          );
        }
        if (oldVersion < 13) {
          // Remove exact duplicate rows (same title + language + content).
          // These can accumulate when seed data identity-matching fails during
          // a content update — the "old" row stays while the "new" row is
          // inserted alongside it.  For each exact-duplicate group we keep
          // the lowest id (preserving any favorites link) and delete the rest.
          await db.execute('''
            DELETE FROM prayers
            WHERE id NOT IN (
              SELECT MIN(id) FROM prayers
              GROUP BY title, language, content
            )
          ''');
        }
        if (oldVersion < 14) {
          // Remove stale Krobo rows with the old category name "Kue Fami Kɛ Ha
          // Gbogboe Ɔ" that was renamed to "KuaeFami Kɛ Ha Gbogboe Ɔ" in the
          // seed data.  The seed-sync orphan cleanup (based on title|language)
          // doesn't catch these because the title stayed the same.
          final staleRows = await db.query(
            'prayers',
            where: 'category = ? AND language = ?',
            whereArgs: ['Kue Fami Kɛ Ha Gbogboe Ɔ', 'Krobo'],
          );
          for (final row in staleRows) {
            final replacement = await db.query(
              'prayers',
              where: 'category = ? AND language = ? AND content = ?',
              whereArgs: ['KuaeFami Kɛ Ha Gbogboe Ɔ', 'Krobo', row['content']],
              limit: 1,
            );
            if (replacement.isNotEmpty) {
              await db.delete(
                'prayers',
                where: 'id = ?',
                whereArgs: [row['id']],
              );
            }
          }
        }
        if (oldVersion < 15) {
          // Rename the language from "Krobo" to "Dangme" to match the
          // updated seed data.  This preserves existing prayer IDs and
          // any favorites linked to them.
          await db.update(
            'prayers',
            {'language': 'Dangme'},
            where: 'language = ?',
            whereArgs: ['Krobo'],
          );
        }
        if (oldVersion < 16) {
          // Category names renamed in seed data.  The seedDatabase()
          // call below handles migration via content+language matching
          // (MatchKind.rename → delete old + insert new).  No explicit
          // SQL needed here — the seed sync after this upgrade block
          // will rewrite the rows with the new titles/categories.
        }
      },
    );

    // Only re-sync the seed data when the JSON files actually changed.
    // The hash of all seed files is stored in preferences; when it matches
    // we skip the (potentially expensive) sync entirely.  We also force a
    // sync when the prayers table is empty, so a fresh or cleared database
    // is always populated.
    const seedHashKey = 'seed_data_hash';
    final prefs = await SharedPreferences.getInstance();
    final lastHash = prefs.getInt(seedHashKey) ?? 0;
    final currentHash = await computeSeedDataHash();
    final countResult = await db.rawQuery('SELECT COUNT(*) AS c FROM prayers');
    final isEmpty = Sqflite.firstIntValue(countResult) == 0;

    if (lastHash != currentHash || isEmpty) {
      try {
        await seedDatabase(db);
        await prefs.setInt(seedHashKey, currentHash);
      } catch (e) {
        // A failed seed sync (e.g. a malformed asset) must never prevent the
        // app from starting. Keep whatever is already in the database and
        // retry on the next launch — the hash is not saved on failure.
        // ignore: avoid_print
        debugPrint('Seed sync failed, keeping existing data: $e');
      }
    }
    return db;
  }

  /// Returns all distinct prayer categories.
  Future<List<String>> getCategories() async {
    final db = await database;
    final result = await db.rawQuery(
      'SELECT DISTINCT category FROM prayers ORDER BY category ASC',
    );
    return result.map((row) => row['category'] as String).toList();
  }

  /// Returns all prayers in the given category.
  Future<List<Prayer>> getPrayersByCategory(String category) async {
    final db = await database;
    final result = await db.query(
      'prayers',
      where: 'category = ?',
      whereArgs: [category],
      orderBy: 'title ASC',
    );
    return result.map((row) => Prayer.fromMap(row)).toList();
  }

  /// Returns all distinct languages used in prayers.
  Future<List<String>> getLanguages() async {
    final db = await database;
    final result = await db.rawQuery(
      'SELECT DISTINCT language FROM prayers '
      'WHERE language IS NOT NULL AND language != "" '
      'ORDER BY language ASC',
    );
    return result.map((row) => row['language'] as String).toList();
  }

  /// Returns categories that have prayers in the given language.
  Future<List<String>> getCategoriesByLanguage(String language) async {
    final db = await database;
    final result = await db.rawQuery(
      'SELECT DISTINCT category FROM prayers WHERE language = ? ORDER BY category ASC',
      [language],
    );
    return result.map((row) => row['category'] as String).toList();
  }

  /// Returns a single prayer by its id, or null if not found.
  Future<Prayer?> getPrayerById(int id) async {
    final db = await database;
    final result = await db.query(
      'prayers',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (result.isEmpty) return null;
    return Prayer.fromMap(result.first);
  }

  /// Full-text search across prayer titles and content.
  Future<List<Prayer>> searchPrayers(String query) async {
    return _searchPrayers(query, null);
  }

  /// Full-text search across prayer titles and content, filtered by language.
  Future<List<Prayer>> searchPrayersByLanguage(
    String query,
    String language,
  ) async {
    return _searchPrayers(query, language);
  }

  Future<List<Prayer>> _searchPrayers(String query, String? language) async {
    final db = await database;
    final pattern = '%$query%';
    final where = language != null
        ? '(title LIKE ? OR content LIKE ? OR prayer_name LIKE ?) AND language = ?'
        : 'title LIKE ? OR content LIKE ? OR prayer_name LIKE ?';
    final whereArgs = language != null
        ? [pattern, pattern, pattern, language]
        : [pattern, pattern, pattern];
    final result = await db.query(
      'prayers',
      where: where,
      whereArgs: whereArgs,
      orderBy: 'title ASC',
    );
    return result.map((row) => Prayer.fromMap(row)).toList();
  }

  /// Inserts a new prayer and returns its generated id.
  Future<int> insertPrayer(Prayer prayer) async {
    final db = await database;
    return await db.insert('prayers', prayer.toMap());
  }

  /// Updates an existing prayer.
  Future<int> updatePrayer(Prayer prayer) async {
    final db = await database;
    return await db.update(
      'prayers',
      prayer.toMap(),
      where: 'id = ?',
      whereArgs: [prayer.id],
    );
  }

  /// Deletes a prayer by id.
  Future<int> deletePrayer(int id) async {
    final db = await database;
    return await db.delete('prayers', where: 'id = ?', whereArgs: [id]);
  }

  /// Returns the total number of prayers.
  Future<int> getPrayerCount() async {
    final db = await database;
    final result = await db.rawQuery('SELECT COUNT(*) AS count FROM prayers');
    return Sqflite.firstIntValue(result) ?? 0;
  }
}
