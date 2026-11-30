import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:sqflite/sqflite.dart';

import '../models/prayer.dart';
import '../services/seed_loader.dart';

/// Set of language values that are managed by seed data.  Rows in these
/// languages that are NOT matched by any current seed entry will be deleted
/// during sync — we never keep orphaned rows around to cause duplicates.
final _seededLanguages = <String>{'Twi', 'Dangme'};

/// The list of JSON seed data file paths, used by both [getSeedPrayers]
/// and [computeSeedDataHash].
const _seedFiles = [
  'assets/data/akuapem_twi_prayers.json',
  'assets/data/akuapem_twi_hidden_words.json',
  'assets/data/krobo_prayers.json',
  'assets/data/krobo_hidden_words_arabic.json',
  'assets/data/krobo_persian_hidden_words.json',
];

/// Cache for seed prayers loaded from JSON assets.
List<Prayer>? _cachedSeedPrayers;

/// Returns the list of all seed prayers used to seed the database.
///
/// Loads from JSON asset files on first call, then caches the result.
/// The optional [bundle] is forwarded to [loadSeedPrayers] for testing.
Future<List<Prayer>> getSeedPrayers({AssetBundle? bundle}) async {
  if (_cachedSeedPrayers != null && bundle == null) return _cachedSeedPrayers!;
  final prayers = await loadSeedPrayers(bundle: bundle);
  if (bundle == null) _cachedSeedPrayers = prayers;
  return prayers;
}

/// Computes a deterministic hash of all seed data JSON file contents.
///
/// Uses FNV-1a hashing over the raw UTF-8 bytes of every seed file.
/// When the hash changes between app launches, the database seed sync
/// is triggered — no manual version bump needed.
///
/// Returns 0 when files cannot be loaded, which will always trigger a
/// re-sync (safe fallback).
Future<int> computeSeedDataHash({AssetBundle? bundle}) async {
  const fnvPrime = 16777619;
  const fnvOffset = 2166136261;
  var hash = fnvOffset;
  final b = bundle ?? rootBundle;

  for (final file in _seedFiles) {
    try {
      final content = await b.loadString(file);
      for (final byte in utf8.encode(content)) {
        hash ^= byte;
        hash = (hash * fnvPrime) & 0xFFFFFFFF;
      }
    } catch (_) {
      // If a file can't be loaded, return 0 to force a re-sync.
      return 0;
    }
  }
  return hash;
}

/// Syncs the seed prayers into the database.
///
/// Matching uses the following identity rules (tried in order):
///   1. `audiopath` — a unique file-level identifier.  When a match is found
///      the existing row is **updated** in place (preserving the id and any
///      favorites link).
///   2. `title + language + content` — exact‑match fallback.  The row is
///      skipped (already in sync).
///   3. `title + language` — the same prayer with different content.  The
///      existing row is updated in place.
///   4. `content + language` — the content is the same but the title (and
///      possibly category) was renamed.  The old row is **deleted** and a
///      fresh one inserted, because the new title/category may differ
///      substantially enough that updating in place could leave stale
///      references.
///
/// After all seed entries are processed, any rows in seeded languages that
/// were never matched are deleted (entries removed from the seed data).
///
/// Using `audiopath` as the primary key prevents the old bug where two
/// different prayers sharing the same title + language would overwrite each
/// other (e.g. the 3 distinct "BANBƆ" prayers or 2 "ABUSUA" prayers).
Future<void> seedDatabase(Database db, {AssetBundle? bundle}) async {
  // Clear the cached seed prayers so we always load fresh data from
  // the JSON files.  This ensures content, title, and category changes
  // are picked up even when the app is hot-reloaded.
  _cachedSeedPrayers = null;
  final seedPrayers = await getSeedPrayers(bundle: bundle);

  // Fetch all existing rows once to avoid N+1 queries.
  final existingRows = await db.query(
    'prayers',
    columns: ['id', 'title', 'language', 'audiopath', 'content'],
  );
  final consumedIds = <int>{};
  var deleteCount = 0;
  var audiopathUpdates = 0;

  // Keep the whole sync in a single transaction.  Without this, every
  // insert and update commits separately, which makes the first launch
  // on slower devices take several seconds.
  await db.transaction((txn) async {
    for (final prayer in seedPrayers) {
      final result = findMatch(existingRows, prayer, consumedIds);

      if (result == null) {
        // No match → insert as new.
        await txn.insert('prayers', prayer.toMap());
        continue;
      }

      final (existingId, matchKind) = result;
      consumedIds.add(existingId);

      if (matchKind == MatchKind.exact) continue; // Already in sync.

      if (matchKind == MatchKind.rename) {
        // Content + language matches but title changed → delete old row and
        // insert a fresh one so the new title/category are used.
        await txn.delete('prayers', where: 'id = ?', whereArgs: [existingId]);
        await txn.insert('prayers', prayer.toMap());
      } else {
        // audiopath or title+language match → update in place.
        await txn.update(
          'prayers',
          prayer.toMap(),
          where: 'id = ?',
          whereArgs: [existingId],
        );
      }
    }

    // ── Delete stale orphaned rows ──
    //
    // Any row in a seeded language whose (title, language) pair does not
    // appear in the current seed data is stale — its title was changed in a
    // seed edit, or the entry was removed entirely.  Delete it so the UI
    // never shows duplicate categories alongside the up-to-date ones.
    //
    // We only touch rows in languages that seed data manages, so
    // user-inserted prayers in other languages are never affected.
    final seedTitleLang = seedPrayers
        .map((p) => '${p.title}|${p.language}')
        .toSet();
    if (seedTitleLang.isNotEmpty) {
      final placeholders = seedTitleLang.map((_) => '?').join(',');
      deleteCount = await txn.delete(
        'prayers',
        where:
            "language IN (${_seededLanguages.map((l) => "'$l'").join(',')})"
            " AND (title || '|' || language) NOT IN ($placeholders)",
        whereArgs: seedTitleLang.toList(),
      );
    }

    // ── Force audiopaths from seed data ──
    //
    // Only updates rows whose audiopath differs from the seed data value.
    // This avoids unnecessary SQL UPDATE commands when nothing changed.
    for (final prayer in seedPrayers) {
      if (prayer.audiopath == null || prayer.audiopath!.isEmpty) continue;
      // Only update if the current DB value differs from the seed value.
      final changed = await txn.update(
        'prayers',
        {'audiopath': prayer.audiopath},
        where:
            'title = ? AND language = ? AND content = ? AND audiopath IS NOT ?',
        whereArgs: [
          prayer.title,
          prayer.language,
          prayer.content,
          prayer.audiopath,
        ],
      );
      audiopathUpdates += changed;
    }
  });

  // ignore: avoid_print
  if (deleteCount > 0) {
    // ignore: avoid_print
    debugPrint('seedDatabase: deleted $deleteCount orphaned rows');
  }
  // ignore: avoid_print
  if (audiopathUpdates > 0) {
    // ignore: avoid_print
    debugPrint('seedDatabase: set audiopath on $audiopathUpdates row(s)');
  }
}

/// The kind of match found by [findMatch].
enum MatchKind { audiopath, exact, contentUpdate, rename }

/// Result of matching a seed prayer against existing database rows.
typedef MatchResult = (int id, MatchKind kind);

/// Returns the database ID of a row matching [prayer] and the kind of match,
/// or null if no match is found.
///
/// Identity matching, tried in priority order:
///   1. **audiopath** — most entries have a unique audio file path.
///   2. **title + language + content** — exact match (already in sync).
///   3. **title + language** — same prayer, content changed.
///   4. **content + language** — same content, prayer was renamed.
///
/// Rows whose [id] is in [consumedIds] are skipped so duplicate-title entries
/// don't all match the same row.
MatchResult? findMatch(
  List<Map<String, dynamic>> existingRows,
  Prayer prayer,
  Set<int> consumedIds,
) {
  for (final row in existingRows) {
    final id = row['id'] as int;
    if (consumedIds.contains(id)) continue;

    // 1. Primary match: audiopath (unique file-level identifier).
    if (prayer.audiopath != null &&
        prayer.audiopath!.isNotEmpty &&
        prayer.audiopath == row['audiopath']) {
      return (id, MatchKind.audiopath);
    }
  }

  for (final row in existingRows) {
    final id = row['id'] as int;
    if (consumedIds.contains(id)) continue;

    final titleMatch = prayer.title == row['title'];
    final langMatch = prayer.language == row['language'];
    final contentMatch = prayer.content == row['content'];

    // 2. Exact match: title + language + content.
    if (titleMatch && langMatch && contentMatch) {
      // If audiopath changed (e.g. newly added to seed data for an
      // existing prayer), treat as content update so the DB row gets
      // the new field.  Without this, the row stays null forever.
      if (prayer.audiopath != row['audiopath']) {
        return (id, MatchKind.contentUpdate);
      }
      return (id, MatchKind.exact);
    }

    // 3. Title + language match → same entry, content changed.
    if (titleMatch && langMatch) {
      return (id, MatchKind.contentUpdate);
    }
  }

  // 4. Content + language match → prayer was renamed (title/category changed).
  //    Only used when audiopath is null — entries with audiopath are matched
  //    reliably by step 1 above.
  if (prayer.audiopath == null || prayer.audiopath!.isEmpty) {
    for (final row in existingRows) {
      final id = row['id'] as int;
      if (consumedIds.contains(id)) continue;
      if (prayer.content == row['content'] &&
          prayer.language == row['language']) {
        return (id, MatchKind.rename);
      }
    }
  }

  return null;
}
