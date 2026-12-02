import 'dart:convert';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:flutter/services.dart';
import 'lyrics_database.dart';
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

  static Future<bool> saveFile(String name, String raw, String mime) async {
    final directory = await (await getTemporaryDirectory()).createTemp('lyrics_');
    try {
      final file = await File('${directory.path}/export').writeAsString(raw, flush: true);
      return await const MethodChannel('music_player/document').invokeMethod<bool>('save', {
        'path': file.path, 'name': name, 'mime': mime,
      }) ?? false;
    } finally {
      await directory.delete(recursive: true);
    }
  }

  static Future<bool> backup() async {
    final rows = await LyricsDatabase.instance.backupRows();
    final raw = jsonEncode({'format': 'music-player-lyrics', 'version': 1, 'rows': rows});
    if (utf8.encode(raw).length > maxBackupBytes) throw const FormatException('Backup too large');
    return saveFile('lyrics-backup.json', raw, 'application/json');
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

  static Future<int?> restore(BuildContext context, Set<String> allowedPaths) async {
    final result = await FilePicker.pickFiles(type: FileType.custom, allowedExtensions: ['json']);
    if (result.isEmpty || !context.mounted) return null;
    final path = result.single.path;
    if (path == null) throw const FormatException('Missing file');
    final raw = await readUtf8File(File(path), maxBackupBytes);
    final rows = decodeBackup(raw, allowedPaths);
    if (!context.mounted) return null;
    final confirmed = await showDialog<bool>(context: context, builder: (context) => AlertDialog(
      title: const Text('歌詞バックアップを復元'),
      content: Text('対象候補: ${rows.length} 曲。音源のパス・サイズ・更新日時が一致し、保存歌詞がない曲だけ復元します。'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('キャンセル')),
        FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('復元')),
      ],
    ));
    if (confirmed != true) return null;
    return LyricsDatabase.instance.restoreRows(rows);
  }
}
