import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:flutter/services.dart';
import 'local_lyrics.dart';

class LyricsTransfer {
  static const maxBackupBytes = 32 * 1024 * 1024;

  static Future<String> readUtf8File(File file, int maxBytes) async {
    final input = await file.open();
    try {
      if (await input.length() > maxBytes) {
        throw const FormatException('File too large');
      }
      final bytes = await input.read(maxBytes + 1);
      if (bytes.length > maxBytes) {
        throw const FormatException('File too large');
      }
      return utf8.decode(bytes);
    } finally {
      await input.close();
    }
  }

  static Future<bool> saveFile(String name, String raw, String mime, {bool suggestMusic = false}) async {
    final directory = await (await getTemporaryDirectory()).createTemp('lyrics_');
    try {
      final file = await File('${directory.path}/export').writeAsString(raw, flush: true);
      return await const MethodChannel('music_player/document').invokeMethod<bool>('save', {
        'path': file.path, 'name': name, 'mime': mime, 'suggestMusic': suggestMusic,
      }) ?? false;
    } finally {
      await directory.delete(recursive: true);
    }
  }

  static List<Map<String, Object?>> decodeBackup(String raw, Set<String> allowedPaths) {
    final data = jsonDecode(raw);
    if (data is! Map || data['format'] != 'music-player-lyrics' ||
        data['version'] != 1 || data['rows'] is! List) throw const FormatException('Invalid backup');
    final rows = <Map<String, Object?>>[];
    final seen = <String>{};
    for (final row in data['rows'] as List) {
      if (row is! Map || row['path'] is! String || row['file_size'] is! int ||
          row['modified_ms'] is! int || row['raw'] is! String ||
          row['source'] is! String || row['updated_ms'] is! int ||
          (row['raw'] as String).length > LocalLyricsLoader.maxBytes) {
        throw const FormatException('Invalid row');
      }
      final path = row['path'] as String;
      if (!seen.add(path)) throw const FormatException('Duplicate path');
      if (!allowedPaths.contains(path)) continue;
      rows.add({for (final key in ['path','file_size','modified_ms','raw','source','updated_ms']) key: row[key]});
    }
    return rows;
  }
}
