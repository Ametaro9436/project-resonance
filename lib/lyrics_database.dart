import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

import 'local_lyrics.dart';

/// App-private lyric overrides. Never writes to the audio file.
class LyricsDatabase {
  LyricsDatabase._();
  static final instance = LyricsDatabase._();
  Future<Database>? _opening;

  static Future<void> _createScanTable(Database db) => db.execute('''
    CREATE TABLE IF NOT EXISTS lyric_scan (
      path TEXT PRIMARY KEY,
      file_size INTEGER NOT NULL,
      modified_ms INTEGER NOT NULL,
      status TEXT NOT NULL
    )
  ''');

  Future<Map<String, String>> scanResults() async {
    final db = await _database();
    final rows = await db.query('lyric_scan');
    final results = <String, String>{};
    for (final row in rows) {
      final path = row['path'] as String;
      try {
        final stat = await File(path).stat();
        if (stat.type == FileSystemEntityType.file &&
            stat.size == row['file_size'] &&
            stat.modified.millisecondsSinceEpoch == row['modified_ms']) {
          results[path] = row['status'] as String;
        }
      } catch (_) {}
    }
    return results;
  }

  Future<void> _record(String path, LocalLyrics? lyrics, FileStat before) async {
    final after = await File(path).stat();
    if (before.type != FileSystemEntityType.file ||
        after.size != before.size || after.modified != before.modified) return;
    final db = await _database();
    await db.insert('lyric_scan', {
      'path': path,
      'file_size': before.size,
      'modified_ms': before.modified.millisecondsSinceEpoch,
      'status': lyrics == null || lyrics.text.isEmpty ? 'missing' :
          lyrics.lines.isEmpty ? 'plain' : 'synced',
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<Database> _open() async {
    final directory = await getApplicationSupportDirectory();
    await directory.create(recursive: true);
    return openDatabase(
      '${directory.path}/lyrics.db',
      version: 2,
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) await _createScanTable(db);
      },
      onCreate: (db, version) async {
        await db.execute('''
        CREATE TABLE lyrics (
          path TEXT PRIMARY KEY,
          file_size INTEGER NOT NULL,
          modified_ms INTEGER NOT NULL,
          raw TEXT NOT NULL,
          source TEXT NOT NULL,
          updated_ms INTEGER NOT NULL
        )
      ''');
        await _createScanTable(db);
      },
    );
  }

  Future<Database> _database() async {
    final opening = _opening ??= _open();
    try {
      return await opening;
    } catch (_) {
      if (identical(_opening, opening)) _opening = null;
      rethrow;
    }
  }

  Future<LocalLyrics?> read(String path) async {
    final stat = await File(path).stat();
    if (stat.type != FileSystemEntityType.file) return null;
    final db = await _database();
    final rows = await db.query('lyrics',
      where: 'path = ? AND file_size = ? AND modified_ms = ?',
      whereArgs: [path, stat.size, stat.modified.millisecondsSinceEpoch],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    final result = LocalLyrics.parse(rows.first['raw'] as String);
    return result;
  }

  /// Only explicit management actions should call this method.
  Future<void> save(String path, String raw, {required String source}) async {
    if (raw.length > LocalLyricsLoader.maxBytes) {
      throw ArgumentError('Invalid lyrics');
    }
    final stat = await File(path).stat();
    if (stat.type != FileSystemEntityType.file) {
      throw StateError('Audio file unavailable');
    }
    final db = await _database();
    await db.insert('lyrics', {
      'path': path,
      'file_size': stat.size,
      'modified_ms': stat.modified.millisecondsSinceEpoch,
      'raw': raw,
      'source': source,
      'updated_ms': DateTime.now().millisecondsSinceEpoch,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
    await _record(path, LocalLyrics.parse(raw), stat);
  }

  Future<List<Map<String, Object?>>> backupRows() async {
    final db = await _database();
    return db.query('lyrics', orderBy: 'path');
  }

  /// Merge only exact file identities, never overwrite existing overrides.
  Future<int> restoreRows(List<Map<String, Object?>> rows) async {
    final db = await _database();
    return db.transaction((txn) async {
      var restored = 0;
      for (final row in rows) {
        final path = row['path'] as String;
        final existing = await txn.query('lyrics', where: 'path = ?', whereArgs: [path], limit: 1);
        if (existing.isNotEmpty) continue;
        final stat = await File(path).stat();
        if (stat.type != FileSystemEntityType.file || stat.size != row['file_size'] ||
            stat.modified.millisecondsSinceEpoch != row['modified_ms']) continue;
        await txn.insert('lyrics', row);
        await txn.delete('lyric_scan', where: 'path = ?', whereArgs: [path]);
        restored++;
      }
      return restored;
    });
  }

  Future<void> delete(String path) async {
    final db = await _database();
    await db.transaction((txn) async {
      await txn.delete('lyrics', where: 'path = ?', whereArgs: [path]);
      await txn.delete('lyric_scan', where: 'path = ?', whereArgs: [path]);
    });
  }

  /// A database failure must not prevent existing local lyrics from loading.
  Future<LocalLyrics?> load(String path, {
    void Function(Map<String, Object?>)? onDiagnostic,
  }) async {
    final before = await File(path).stat();
    LocalLyrics? saved;
    try {
      saved = await read(path).timeout(const Duration(seconds: 2));
    } catch (error) {
      onDiagnostic?.call({'source': 'lyrics_db', 'errorType': error.runtimeType.toString()});
    }
    if (saved != null) {
      onDiagnostic?.call({
        'source': 'lyrics_db',
        'found': saved.text.isNotEmpty,
        'syncedLines': saved.lines.length,
      });
      try { await _record(path, saved, before); } catch (_) {}
      return saved;
    }
    final result = await LocalLyricsLoader.load(path, onDiagnostic: onDiagnostic);
    try { await _record(path, result, before); } catch (_) {}
    return result;
  }
}
