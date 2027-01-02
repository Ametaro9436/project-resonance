import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:on_audio_query_pluse/on_audio_query.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'lyrics_database.dart';
import 'lyrics_preferences.dart';
import 'lyrics_transfer.dart';
import 'player_appearance.dart';

enum BackupScope {
  lyrics('歌詞'),
  settings('設定'),
  playlists('プレイリスト');

  const BackupScope(this.label);
  final String label;
}

class PlayerBackup {
  static const playlistKey = 'my_music_player_playlists_v1';
  static const format = 'tonexa-backup';
  static const _listKeys = {
    'player_appearance',
    'player_utility_layout',
    'player_navigation_layout',
  };
  static const _boolKeys = {
    LyricsPreferences.autoKey,
    PlayerAppearance.legacyArtworkKey,
  };
  static const _durationKey = 'operation_message_duration';
  static const _settingsKeys = {..._listKeys, ..._boolKeys, _durationKey};

  static Future<bool> save(
    Set<BackupScope> sections,
    List<SongModel> songs,
  ) async {
    if (sections.isEmpty) throw const FormatException('No sections selected');
    final prefs = await SharedPreferences.getInstance();
    final paths = {for (final song in songs) song.id: song.data};
    final data = <String, Object?>{'format': format, 'version': 1};
    if (sections.contains(BackupScope.lyrics)) {
      data['lyrics'] = {
        'format': 'music-player-lyrics',
        'version': 1,
        'rows': await LyricsDatabase.instance.backupRows(),
      };
      data['offsets'] = {
        for (final path in paths.values.toSet())
          if (prefs.getInt(LyricsPreferences.offsetKey(path))
              case final int value)
            path: value,
      };
    }
    if (sections.contains(BackupScope.settings)) {
      data['settings'] = {for (final key in _settingsKeys) key: prefs.get(key)};
    }
    if (sections.contains(BackupScope.playlists)) {
      final stored = jsonDecode(prefs.getString(playlistKey) ?? '{}') as Map;
      data['playlists'] = {
        for (final entry in stored.entries)
          entry.key: [
            for (final id in entry.value as List)
              if (paths[id] case final String path) path,
          ],
      };
    }
    final raw = jsonEncode(data);
    if (utf8.encode(raw).length > LyricsTransfer.maxBackupBytes) {
      throw const FormatException('Backup too large');
    }
    return LyricsTransfer.saveFile(
      fileName(sections, DateTime.now()),
      raw,
      'application/json',
      suggestMusic: true,
    );
  }

  static String fileName(Set<BackupScope> sections, DateTime timestamp) {
    final prefix = switch (sections.length == 1 ? sections.single : null) {
      BackupScope.settings => 'Setting',
      BackupScope.playlists => 'Playlist',
      BackupScope.lyrics => 'Lyrics',
      null => 'Tonexa',
    };
    final iso = timestamp.toIso8601String();
    final date = iso.substring(0, 10);
    final time = iso.substring(11, 19).replaceAll(':', '');
    return '${prefix}_backup_${date}_$time.json';
  }

  static Future<String?> pick() async {
    final result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['json'],
    );
    if (result.isEmpty) return null;
    final path = result.single.path;
    if (path == null) throw const FormatException('Missing file');
    return LyricsTransfer.readUtf8File(
      File(path),
      LyricsTransfer.maxBackupBytes,
    );
  }

  static Set<BackupScope> availableSections(String raw) {
    final data = _readBackup(raw);
    if (data['format'] == 'music-player-lyrics') return {BackupScope.lyrics};
    final sections = {
      for (final section in BackupScope.values)
        if (data.containsKey(section.name)) section,
    };
    if (sections.isEmpty) throw const FormatException('Backup has no sections');
    return sections;
  }

  static Map _readBackup(String raw) {
    final data = jsonDecode(raw);
    if (data is! Map ||
        data['version'] != 1 ||
        (data['format'] != format && data['format'] != 'music-player-lyrics')) {
      throw const FormatException('Unknown backup format');
    }
    return data;
  }

  static BackupRestore decode(
    String raw,
    Set<BackupScope> sections,
    List<SongModel> songs,
  ) {
    final data = _readBackup(raw);
    final ids = {for (final song in songs.reversed) song.data: song.id};
    final paths = ids.keys.toSet();
    if (data['format'] == 'music-player-lyrics' &&
        sections.contains(BackupScope.lyrics)) {
      return BackupRestore(lyrics: LyricsTransfer.decodeBackup(raw, paths));
    }
    final preferences = <String, Object?>{};
    final offsets = <String, int>{};
    List<Map<String, Object?>>? lyrics;
    if (sections.contains(BackupScope.lyrics) && data.containsKey('lyrics')) {
      lyrics = LyricsTransfer.decodeBackup(jsonEncode(data['lyrics']), paths);
      final storedOffsets = data['offsets'] ?? const {};
      if (storedOffsets is! Map) throw const FormatException('Invalid offsets');
      for (final entry in storedOffsets.entries) {
        final key = entry.key;
        final value = entry.value;
        if (key is! String || value is! int || value.abs() > 5000) {
          throw const FormatException('Invalid offset');
        }
        if (paths.contains(key)) {
          offsets[LyricsPreferences.offsetKey(key)] = value;
        }
      }
    }

    final hasSettings =
        sections.contains(BackupScope.settings) && data.containsKey('settings');
    if (hasSettings) {
      final settings = data['settings'];
      if (settings is! Map) throw const FormatException('Invalid settings');
      for (final key in _settingsKeys.where(settings.containsKey)) {
        final value = settings[key];
        if (value == null) {
          preferences[key] = null;
        } else if (_listKeys.contains(key) &&
            value is List &&
            value.every((element) => element is String)) {
          preferences[key] = List<String>.from(value);
        } else if ((_boolKeys.contains(key) && value is bool) ||
            (key == _durationKey && value is String)) {
          preferences[key] = value;
        } else {
          throw const FormatException('Invalid setting');
        }
      }
    }

    Map<String, List<int>>? playlists;
    var missingTracks = 0;
    if (sections.contains(BackupScope.playlists) &&
        data.containsKey('playlists')) {
      final stored = data['playlists'];
      if (stored is! Map) throw const FormatException('Invalid playlists');
      playlists = {};
      for (final entry in stored.entries) {
        final tracks = entry.value;
        if (entry.key is! String ||
            tracks is! List ||
            !tracks.every((track) => track is String)) {
          throw const FormatException('Invalid playlist');
        }
        final matched = <int>{};
        for (final track in tracks) {
          final id = ids[track];
          if (id == null) {
            missingTracks++;
          } else {
            matched.add(id);
          }
        }
        playlists[entry.key as String] = matched.toList();
      }
    }
    if (lyrics == null && !hasSettings && playlists == null) {
      throw const FormatException('No selected section found');
    }
    return BackupRestore(
      lyrics: lyrics,
      offsets: offsets,
      preferences: preferences,
      hasSettings: hasSettings,
      playlists: playlists,
      missingTracks: missingTracks,
    );
  }
}

class BackupRestore {
  const BackupRestore({
    this.lyrics,
    this.offsets = const {},
    this.preferences = const {},
    this.hasSettings = false,
    this.playlists,
    this.missingTracks = 0,
  });

  final List<Map<String, Object?>>? lyrics;
  final Map<String, int> offsets;
  final Map<String, Object?> preferences;
  final bool hasSettings;
  final Map<String, List<int>>? playlists;
  final int missingTracks;

  Future<int?> apply() async {
    final prefs = await SharedPreferences.getInstance();
    final updates = <String, Object?>{
      ...preferences,
      for (final entry in offsets.entries)
        if (!prefs.containsKey(entry.key)) entry.key: entry.value,
    };
    if (playlists case final imported?) {
      final existing = jsonDecode(
        prefs.getString(PlayerBackup.playlistKey) ?? '{}',
      ) as Map<String, dynamic>;
      // Preserve local playlists. Imported names are suffixed on conflicts.
      for (final entry in imported.entries) {
        var name = entry.key;
        var suffix = 2;
        while (existing.containsKey(name) &&
            jsonEncode(existing[name]) != jsonEncode(entry.value)) {
          name = '${entry.key} (${suffix++})';
        }
        existing[name] = entry.value;
      }
      updates[PlayerBackup.playlistKey] = jsonEncode(existing);
    }
    final previous = {for (final key in updates.keys) key: prefs.get(key)};
    final attempted = <String>[];
    try {
      for (final entry in updates.entries) {
        attempted.add(entry.key);
        await _write(prefs, entry.key, entry.value);
      }
      final rows = lyrics;
      return rows == null
          ? null
          : await LyricsDatabase.instance.restoreRows(rows);
    } catch (_) {
      var rollbackFailed = false;
      for (final key in attempted.reversed) {
        try {
          await _write(prefs, key, previous[key]);
        } catch (_) {
          rollbackFailed = true;
        }
      }
      if (rollbackFailed) throw const BackupRollbackException();
      rethrow;
    }
  }

  static Future<void> _write(
    SharedPreferences prefs,
    String key,
    Object? value,
  ) async {
    final saved = await switch (value) {
      null => prefs.remove(key),
      String value => prefs.setString(key, value),
      List<String> value => prefs.setStringList(key, value),
      bool value => prefs.setBool(key, value),
      int value => prefs.setInt(key, value),
      _ => throw const FormatException('Unsupported preference'),
    };
    if (!saved) throw StateError('Could not save backup preference');
  }
}

class BackupRollbackException implements Exception {
  const BackupRollbackException();
}
