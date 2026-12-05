import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';

const _sharePrefix = 'share_';
const _retention = Duration(days: 1);

Future<File> writeNowPlayingShareArtwork(
  Uint8List bytes, {
  Directory? cacheDirectory,
  DateTime? now,
}) async {
  final cache = cacheDirectory ?? await getTemporaryDirectory();
  final root = await Directory(
    '${cache.path}${Platform.pathSeparator}now-playing-shares',
  ).create(recursive: true);

  // The receiving app may read the image after the share sheet returns.
  final cutoff = (now ?? DateTime.now()).subtract(_retention);
  try {
    await for (final entry in root.list(followLinks: false)) {
      if (entry is! Directory ||
          !entry.path
              .split(Platform.pathSeparator)
              .last
              .startsWith(_sharePrefix)) {
        continue;
      }
      try {
        if ((await entry.stat()).modified.isBefore(cutoff)) {
          await entry.delete(recursive: true);
        }
      } on FileSystemException {
        // Cleanup failures must not prevent sharing.
      }
    }
  } on FileSystemException {
    // The cache may have been cleared since it was opened.
  }

  final directory = await root.createTemp(_sharePrefix);
  final uniqueName = directory.path.split(Platform.pathSeparator).last;
  final file = File(
    '${directory.path}${Platform.pathSeparator}now_playing_artwork_$uniqueName.jpg',
  );
  return file.writeAsBytes(bytes, flush: true);
}
