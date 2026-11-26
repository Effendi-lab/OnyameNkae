import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:onyame_nkae/models/prayer.dart';
import 'package:onyame_nkae/data/seed_data.dart';

/// A fake asset bundle that returns JSON from an in-memory map.
class _TestBundle extends CachingAssetBundle {
  final Map<String, String> _assets;

  _TestBundle(this._assets);

  @override
  Future<ByteData> load(String key) async {
    throw UnimplementedError('load() not used in tests');
  }

  @override
  Future<String> loadString(String key, {bool cache = true}) async {
    return _assets[key] ?? '';
  }
}

/// Build a list of seed JSON files with the given prayers.
Map<String, String> _buildTestAssets(Map<String, List<Prayer>> groups) {
  final assets = <String, String>{};
  for (final e in groups.entries) {
    final list = e.value.map((p) => p.toJson()).toList();
    assets['assets/data/${e.key}.json'] = jsonEncode(list);
  }
  return assets;
}

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  // Build test prayers for use in both findMatch and seedDatabase tests.
  final testPrayers = {
    'akuapem_twi_prayers': [
      Prayer(
        id: null,
        title: 'TEST PRAYER ONE',
        category: 'Test Category',
        content: 'Test content one.',
        author: "Bahá'u'lláh",
        language: 'Twi',
        audiopath: 'audios/test1.mp3',
      ),
      Prayer(
        id: null,
        title: 'TEST PRAYER TWO',
        category: 'Test Category',
        content: 'Test content two.',
        author: 'Báb',
        language: 'Twi',
      ),
    ],
    'akuapem_twi_hidden_words': <Prayer>[],
    'krobo_prayers': [
      Prayer(
        id: null,
        title: 'TEST KROBO ONE',
        category: 'Wekuhi',
        content: 'Krobo test content.',
        author: "Bahá'u'lláh",
        language: 'Krobo',
      ),
    ],
    'krobo_hidden_words_arabic': <Prayer>[],
    'krobo_persian_hidden_words': <Prayer>[],
  };

  group('findMatch', () {
    late List<Map<String, dynamic>> existingRows;

    setUp(() {
      existingRows = [
        {
          'id': 1,
          'title': 'PRAYER ONE',
          'language': 'Twi',
          'audiopath': 'audios/prayer1.mp3',
          'content': 'Content one',
        },
        {
          'id': 2,
          'title': 'PRAYER TWO',
          'language': 'Twi',
          'audiopath': null,
          'content': 'Content two',
        },
        {
          'id': 3,
          'title': 'PRAYER THREE',
          'language': 'Krobo',
          'audiopath': null,
          'content': 'Content three',
        },
        {
          'id': 4,
          'title': 'OLD TITLE',
          'language': 'Twi',
          'audiopath': null,
          'content': 'Old content',
        },
      ];
    });

    test('matches by audiopath', () {
      final prayer = Prayer(
        title: 'PRAYER ONE',
        category: 'Test',
        content: 'Content one',
        language: 'Twi',
        audiopath: 'audios/prayer1.mp3',
      );
      final result = findMatch(existingRows, prayer, {});
      expect(result, isNotNull);
      final (id, kind) = result!;
      expect(id, 1);
      expect(kind, MatchKind.audiopath);
    });

    test('exact match by title + language + content', () {
      final prayer = Prayer(
        title: 'PRAYER TWO',
        category: 'Test',
        content: 'Content two',
        language: 'Twi',
      );
      final result = findMatch(existingRows, prayer, {});
      expect(result, isNotNull);
      final (id, kind) = result!;
      expect(id, 2);
      expect(kind, MatchKind.exact);
    });

    test('title + language match (content changed) returns contentUpdate', () {
      final prayer = Prayer(
        title: 'PRAYER TWO',
        category: 'Test',
        content: 'Updated content',
        language: 'Twi',
      );
      final result = findMatch(existingRows, prayer, {});
      expect(result, isNotNull);
      final (id, kind) = result!;
      expect(id, 2);
      expect(kind, MatchKind.contentUpdate);
    });

    test('content + language match (title changed) returns rename', () {
      final prayer = Prayer(
        title: 'NEW TITLE',
        category: 'Changed Category',
        content: 'Old content',
        language: 'Twi',
      );
      final result = findMatch(existingRows, prayer, {});
      expect(result, isNotNull);
      final (id, kind) = result!;
      expect(id, 4);
      expect(kind, MatchKind.rename);
    });

    test('returns null for completely new prayer', () {
      final prayer = Prayer(
        title: 'BRAND NEW',
        category: 'Test',
        content: 'Brand new content',
        language: 'Twi',
      );
      final result = findMatch(existingRows, prayer, {});
      expect(result, isNull);
    });

    test('skips consumed IDs', () {
      final prayer = Prayer(
        title: 'PRAYER ONE',
        category: 'Test',
        content: 'Content one',
        language: 'Twi',
        audiopath: 'audios/prayer1.mp3',
      );
      final result = findMatch(existingRows, prayer, {1});
      expect(result, isNull);
    });

    test('audiopath change on exact match returns contentUpdate', () {
      final prayer = Prayer(
        title: 'PRAYER TWO',
        category: 'Test',
        content: 'Content two',
        language: 'Twi',
        audiopath: 'audios/new_path.mp3',
      );
      final result = findMatch(existingRows, prayer, {});
      expect(result, isNotNull);
      final (id, kind) = result!;
      expect(id, 2);
      expect(kind, MatchKind.contentUpdate);
    });

    test('rename not used when audiopath is present', () {
      final prayer = Prayer(
        title: 'RENAMED',
        category: 'Test',
        content: 'Old content',
        language: 'Twi',
        audiopath: 'audios/renamed.mp3',
      );
      final result = findMatch(existingRows, prayer, {});
      expect(result, isNull);
    });

    test('matches duplicate titles by content', () {
      existingRows.addAll([
        {
          'id': 5,
          'title': 'DUPLICATE TITLE',
          'language': 'Krobo',
          'audiopath': null,
          'content': 'Verse one',
        },
        {
          'id': 6,
          'title': 'DUPLICATE TITLE',
          'language': 'Krobo',
          'audiopath': null,
          'content': 'Verse two',
        },
      ]);

      final prayer = Prayer(
        title: 'DUPLICATE TITLE',
        category: 'Test',
        content: 'Verse one',
        language: 'Krobo',
      );
      final result = findMatch(existingRows, prayer, {});
      expect(result, isNotNull);
      final (id, kind) = result!;
      expect(kind, MatchKind.exact);
      expect(id, 5);
    });
  });

  group('seedDatabase end-to-end', () {
    late Database db;
    late AssetBundle testBundle;

    setUp(() {
      testBundle = _TestBundle(_buildTestAssets(testPrayers));
    });

    setUp(() async {
      db = await databaseFactory.openDatabase(inMemoryDatabasePath);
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
    });

    tearDown(() async {
      await db.close();
    });

    test('inserts all seed prayers into empty database', () async {
      await seedDatabase(db, bundle: testBundle);
      final count = Sqflite.firstIntValue(
        await db.rawQuery('SELECT COUNT(*) FROM prayers'),
      )!;
      // 2 Twi prayers + 1 Krobo prayer = 3
      expect(count, 3);
    });

    test('is idempotent — second run does not duplicate', () async {
      await seedDatabase(db, bundle: testBundle);
      final count1 = Sqflite.firstIntValue(
        await db.rawQuery('SELECT COUNT(*) FROM prayers'),
      )!;

      await seedDatabase(db, bundle: testBundle);
      final count2 = Sqflite.firstIntValue(
        await db.rawQuery('SELECT COUNT(*) FROM prayers'),
      )!;

      expect(count2, equals(count1));
    });

    test('updates existing prayer when content changes', () async {
      await seedDatabase(db, bundle: testBundle);

      await db.update('prayers', {
        'content': 'Manually modified content',
      }, where: 'id = (SELECT MIN(id) FROM prayers)');

      await seedDatabase(db, bundle: testBundle);

      final modified = await db.rawQuery(
        'SELECT content FROM prayers WHERE id = (SELECT MIN(id) FROM prayers)',
      );
      expect(modified.first['content'], 'Test content one.');
    });
  });
}
