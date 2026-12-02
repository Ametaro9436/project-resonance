import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_music_player/artwork_image_cache.dart';
import 'package:on_audio_query_pluse/on_audio_query.dart';

void main() {
  const request = ArtworkRequest(
    id: 12,
    type: ArtworkType.ALBUM,
    size: 200,
    quality: 50,
  );

  test('shares an in-flight request and caches successful artwork', () async {
    final completer = Completer<Uint8List?>();
    var loaderCalls = 0;
    final cache = ArtworkImageCache(
      loader: (_) {
        loaderCalls++;
        return completer.future;
      },
    );

    final first = cache.load(request);
    final second = cache.load(request);
    expect(identical(first, second), isTrue);
    expect(loaderCalls, 1);

    final bytes = Uint8List.fromList([1, 2, 3]);
    completer.complete(bytes);
    expect(await first, same(bytes));
    expect(await cache.load(request), same(bytes));
    expect(loaderCalls, 1);
  });

  test(
    'uses separate cache entries for different request sizes and quality',
    () async {
      var loaderCalls = 0;
      final cache = ArtworkImageCache(
        loader: (_) async => Uint8List.fromList([++loaderCalls]),
      );
      const highResolutionRequest = ArtworkRequest(
        id: 12,
        type: ArtworkType.ALBUM,
        size: 640,
        quality: 90,
      );

      await cache.load(request);
      await cache.load(highResolutionRequest);

      expect(loaderCalls, 2);
      expect(cache.takeDiagnosticSnapshot()['entries'], 2);
    },
  );

  test(
    'selects a bounded artwork size for the physical display dimensions',
    () {
      expect(
        artworkRequestSizeForDisplay(
          logicalWidth: 180,
          logicalHeight: 180,
          devicePixelRatio: 2,
        ),
        512,
      );
      expect(
        artworkRequestSizeForDisplay(
          logicalWidth: 180,
          logicalHeight: 180,
          devicePixelRatio: 3,
        ),
        640,
      );
      expect(
        artworkRequestSizeForDisplay(
          logicalWidth: 200,
          logicalHeight: 200,
          devicePixelRatio: 3.5,
        ),
        768,
      );
      expect(
        artworkRequestSizeForDisplay(
          logicalWidth: double.infinity,
          logicalHeight: 200,
          devicePixelRatio: 3,
        ),
        512,
      );
    },
  );

  test(
    'does not cache failed results and invalidates on library refresh',
    () async {
      var loaderCalls = 0;
      final cache = ArtworkImageCache(
        loader: (_) async {
          loaderCalls++;
          if (loaderCalls == 1) throw StateError('artwork unavailable');
          if (loaderCalls == 2) return null;
          return Uint8List.fromList([4, 5]);
        },
      );

      expect(await cache.load(request), isNull);
      expect(await cache.load(request), isNull);
      expect(await cache.load(request), isNotNull);
      expect(loaderCalls, 3);

      cache.invalidateAll();
      await cache.load(request);
      expect(loaderCalls, 4);
    },
  );

  test(
    'evicts least recently used entries when the entry cap is reached',
    () async {
      var loaderCalls = 0;
      final cache = ArtworkImageCache(
        maxEntries: 2,
        loader: (_) async {
          loaderCalls++;
          return Uint8List.fromList([loaderCalls]);
        },
      );
      const otherRequest = ArtworkRequest(
        id: 13,
        type: ArtworkType.ALBUM,
        size: 200,
        quality: 50,
      );
      const thirdRequest = ArtworkRequest(
        id: 14,
        type: ArtworkType.ALBUM,
        size: 200,
        quality: 50,
      );

      await cache.load(request);
      await cache.load(otherRequest);
      await cache.load(request);
      await cache.load(thirdRequest);
      await cache.load(otherRequest);

      expect(loaderCalls, 4);
      expect(cache.takeDiagnosticSnapshot()['entries'], 2);
    },
  );

  test('keeps cached bytes within the configured byte cap', () async {
    var loaderCalls = 0;
    final cache = ArtworkImageCache(
      maxBytes: 2,
      loader: (_) async {
        loaderCalls++;
        return Uint8List.fromList([loaderCalls, loaderCalls]);
      },
    );
    const otherRequest = ArtworkRequest(
      id: 13,
      type: ArtworkType.ALBUM,
      size: 200,
      quality: 50,
    );

    await cache.load(request);
    await cache.load(otherRequest);
    await cache.load(request);

    final stats = cache.takeDiagnosticSnapshot();
    expect(loaderCalls, 3);
    expect(stats['cachedBytes'], 2);
    expect(stats['entries'], 1);
  });

  testWidgets('a parent rebuild does not restart the artwork future', (
    tester,
  ) async {
    final completer = Completer<Uint8List?>();
    var loaderCalls = 0;
    final cache = ArtworkImageCache(
      loader: (_) {
        loaderCalls++;
        return completer.future;
      },
    );
    late StateSetter rebuildParent;

    await tester.pumpWidget(
      MaterialApp(
        home: StatefulBuilder(
          builder: (context, setState) {
            rebuildParent = setState;
            return CachedArtworkWidget(
              id: request.id,
              type: request.type,
              size: request.size,
              quality: request.quality,
              cache: cache,
              nullArtworkWidget: const Icon(Icons.album),
            );
          },
        ),
      ),
    );
    expect(loaderCalls, 1);

    rebuildParent(() {});
    await tester.pump();
    expect(loaderCalls, 1);

    completer.complete(null);
    await tester.pump();
    await tester.pump();
    expect(loaderCalls, 1);
  });
}
