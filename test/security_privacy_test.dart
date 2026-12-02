import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:my_music_player/diagnostic_logger.dart';
import 'package:my_music_player/local_music_library.dart';
import 'package:my_music_player/lyrics_transfer.dart';

void main() {
  test('music folder membership excludes sibling and traversal paths', () {
    const library = LocalMusicLibrary();
    expect(library.isInMusicFolder('/sdcard/Music/song.flac'), isTrue);
    expect(library.isInMusicFolder('/sdcard/MusicArchive/song.flac'), isFalse);
    expect(library.isInMusicFolder('/sdcard/Music/../song.flac'), isFalse);
    expect(library.isInMusicFolder('/sdcard/Music/./song.flac'), isFalse);
  });

  test(
    'lyrics import accepts the byte limit and rejects excess or bad UTF-8',
    () async {
      final directory = await Directory.systemTemp.createTemp('tonexa_test_');
      addTearDown(() => directory.delete(recursive: true));
      final file = File('${directory.path}/input');
      await file.writeAsString('歌');
      expect(await LyricsTransfer.readUtf8File(file, 3), '歌');
      await expectLater(
        LyricsTransfer.readUtf8File(file, 2),
        throwsFormatException,
      );
      await file.writeAsBytes([255]);
      await expectLater(
        LyricsTransfer.readUtf8File(file, 3),
        throwsFormatException,
      );
    },
  );

  test('lyrics restore only accepts exact paths from the current library', () {
    const backup = '''
      {"format":"music-player-lyrics","version":1,"rows":[
        {"path":"/sdcard/Music/a.flac","file_size":1,"modified_ms":1,
         "raw":"lyrics","source":"manual","updated_ms":1},
        {"path":"/sdcard/Music/../a.flac","file_size":1,"modified_ms":1,
         "raw":"lyrics","source":"manual","updated_ms":1}
      ]}
    ''';
    final rows = LyricsTransfer.decodeBackup(backup, {'/sdcard/Music/a.flac'});
    expect(rows.map((row) => row['path']), ['/sdcard/Music/a.flac']);
  });

  test('diagnostics keep safe metrics without free text or identifiers', () {
    expect(
      DiagnosticLogger.safeFields({
        'queueLength': 3,
        'positionMs': 1000,
        'playing': true,
        'processingState': 'ready',
        'songId': 123,
        'message': 'private device data',
        'path': '/storage/emulated/0/Music/demo.flac',
        'durationMs': '/tmp/private',
        'error': {'token': 'placeholder'},
        'elapsedUs': double.infinity,
      }),
      {
        'queueLength': 3,
        'positionMs': 1000,
        'playing': true,
        'processingState': 'ready',
      },
    );
  });
}
