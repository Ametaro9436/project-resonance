import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:my_music_player/now_playing_share_artwork.dart';

void main() {
  late Directory cache;

  setUp(() async {
    cache = await Directory.systemTemp.createTemp('tonexa-share-test-');
  });

  tearDown(() => cache.delete(recursive: true));

  test('each share has a unique JPEG name and its own bytes', () async {
    final files = await Future.wait([
      writeNowPlayingShareArtwork(
        Uint8List.fromList([1]),
        cacheDirectory: cache,
      ),
      writeNowPlayingShareArtwork(
        Uint8List.fromList([2]),
        cacheDirectory: cache,
      ),
    ]);
    final names = files.map((file) => file.uri.pathSegments.last).toList();
    expect(names, everyElement(endsWith('.jpg')));
    expect(names.toSet(), hasLength(2));
    expect(await files[0].readAsBytes(), [1]);
    expect(await files[1].readAsBytes(), [2]);
  });

  test(
    'a later share prunes aged share folders and preserves recent files',
    () async {
      final first = await writeNowPlayingShareArtwork(
        Uint8List(1),
        cacheDirectory: cache,
      );
      final unrelated = await Directory('${first.parent.parent.path}/unrelated')
          .create();
      final second = await writeNowPlayingShareArtwork(
        Uint8List(1),
        cacheDirectory: cache,
      );
      expect(await first.exists(), isTrue);
      expect(await second.exists(), isTrue);

      final third = await writeNowPlayingShareArtwork(
        Uint8List(1),
        cacheDirectory: cache,
        now: DateTime.now().add(const Duration(days: 2)),
      );
      expect(await first.parent.exists(), isFalse);
      expect(await second.parent.exists(), isFalse);
      expect(await unrelated.exists(), isTrue);
      expect(await third.exists(), isTrue);
    },
  );
}
