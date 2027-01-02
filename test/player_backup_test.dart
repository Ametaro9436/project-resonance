import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:on_audio_query_pluse/on_audio_query.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:my_music_player/player_backup.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('names backups by selection with a date and time', () {
    final timestamp = DateTime(2027, 1, 2, 3, 4, 5);
    const suffix = '_backup_2027-01-02_030405.json';
    for (final entry in {
      BackupScope.settings: 'Setting',
      BackupScope.playlists: 'Playlist',
      BackupScope.lyrics: 'Lyrics',
    }.entries) {
      expect(
        PlayerBackup.fileName({entry.key}, timestamp),
        entry.value + suffix,
      );
      expect(
        PlayerBackup.fileName(
          BackupScope.values.where((section) => section != entry.key).toSet(),
          timestamp,
        ),
        'Tonexa$suffix',
      );
    }
    expect(
      PlayerBackup.fileName(BackupScope.values.toSet(), timestamp),
      'Tonexa$suffix',
    );
  });

  final songs = [
    SongModel({'_id': 42, '_data': '/storage/Music/song.flac'}),
  ];

  String bundle(Map<String, Object?> sections) =>
      jsonEncode({'format': PlayerBackup.format, 'version': 1, ...sections});

  test(
    'restores selected playlists by path and preserves local names',
    () async {
      SharedPreferences.setMockInitialValues({
        PlayerBackup.playlistKey: '{"Favorites":[7]}',
      });
      final backup = PlayerBackup.decode(
        bundle({
          'settings': {'operation_message_duration': 'short'},
          'playlists': {
            'Favorites': [
              '/storage/Music/song.flac',
              '/storage/Music/missing.flac',
            ],
          },
        }),
        {BackupScope.playlists},
        songs,
      );
      expect(backup.missingTracks, 1);
      await backup.apply();
      await backup.apply();
      final prefs = await SharedPreferences.getInstance();
      expect(jsonDecode(prefs.getString(PlayerBackup.playlistKey)!), {
        'Favorites': [7],
        'Favorites (2)': [42],
      });
      expect(prefs.containsKey('operation_message_duration'), isFalse);
    },
  );

  test('restores known settings, preserving unrelated preferences', () async {
    SharedPreferences.setMockInitialValues({
      'player_appearance': ['old'],
      'playback_resume_v1': 'keep',
    });
    final backup = PlayerBackup.decode(
      bundle({
        'settings': {
          'player_appearance': null,
          'operation_message_duration': 'short',
          'playback_resume_v1': 'ignore',
        },
      }),
      BackupScope.values.toSet(),
      songs,
    );
    await backup.apply();
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.containsKey('player_appearance'), isFalse);
    expect(prefs.getString('operation_message_duration'), 'short');
    expect(prefs.getString('playback_resume_v1'), 'keep');
  });

  test(
    'reads legacy lyrics backup and rejects missing or malformed sections',
    () {
      const legacy = '{"format":"music-player-lyrics","version":1,"rows":[]}';
      expect(
        PlayerBackup.decode(legacy, {BackupScope.lyrics}, songs).lyrics,
        isEmpty,
      );
      expect(
        () => PlayerBackup.decode(legacy, {BackupScope.playlists}, songs),
        throwsFormatException,
      );
      expect(
        () => PlayerBackup.decode(
          bundle({
            'settings': {
              'player_appearance': [1],
            },
          }),
          BackupScope.values.toSet(),
          songs,
        ),
        throwsFormatException,
      );
    },
  );
  test('detects present sections and accepts a partial combination', () {
    final raw = bundle({
      'lyrics': {'format': 'music-player-lyrics', 'version': 1, 'rows': []},
      'settings': {'operation_message_duration': 'short'},
      'playlists': {
        'Favorites': ['/storage/Music/song.flac'],
      },
    });
    expect(PlayerBackup.availableSections(raw), BackupScope.values.toSet());
    final backup = PlayerBackup.decode(raw, {
      BackupScope.lyrics,
      BackupScope.playlists,
    }, songs);
    expect(backup.lyrics, isEmpty);
    expect(backup.hasSettings, isFalse);
    expect(backup.playlists, {
      'Favorites': [42],
    });
    expect(PlayerBackup.availableSections(bundle({'settings': {}})), {
      BackupScope.settings,
    });
    expect(
      PlayerBackup.availableSections(
        '{"format":"music-player-lyrics","version":1,"rows":[]}',
      ),
      {BackupScope.lyrics},
    );
  });
}
