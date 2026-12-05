import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:my_music_player/artwork_image_cache.dart';
import 'package:my_music_player/notification_artwork.dart';

void main() {
  testWidgets('a stalled query publishes no art after three seconds', (
    tester,
  ) async {
    final stalled = Completer<Uint8List?>();
    final artwork = NotificationArtwork(
      images: ArtworkImageCache(loader: (_) => stalled.future),
    );
    final results = <Uri?>[];
    artwork.select('1', results.add);
    await tester.pump(const Duration(seconds: 2));
    expect(results, isEmpty);
    await tester.pump(const Duration(seconds: 1));
    expect(results, [null]);
    stalled.complete(null);
    await tester.pump();
    expect(results, [null]);
  });

  testWidgets('coalesces skips and never publishes superseded artwork', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final root = await Directory.systemTemp.createTemp(
        'notification_artwork',
      );
      addTearDown(() => root.delete(recursive: true));
      final first = Completer<Uint8List?>();
      final started = Completer<void>();
      final requests = <int>[];
      final artwork = NotificationArtwork(
        cacheDirectory: () async => root,
        images: ArtworkImageCache(
          loader: (request) {
            requests.add(request.id);
            if (request.id == 1) {
              started.complete();
              return first.future;
            }
            return Future.value(null);
          },
        ),
      );
      final published = <String>[];
      final done = Completer<Uri?>();
      artwork.select('1', (_) => published.add('1'));
      await started.future;
      artwork.select('2', (_) => published.add('2'));
      artwork.select('3', done.complete);
      first.complete(null);
      expect(await done.future, isNull);
      expect(requests, [1, 3]);
      expect(published, isEmpty);
    });
  });

  testWidgets('resizes large art, reuses files and evicts at the limit', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final root = await Directory.systemTemp.createTemp(
        'notification_artwork',
      );
      addTearDown(() => root.delete(recursive: true));
      final recorder = ui.PictureRecorder();
      ui.Canvas(recorder)
          .drawColor(const ui.Color(0xFFFFFFFF), ui.BlendMode.src);
      final picture = recorder.endRecording();
      final image = await picture.toImage(512, 128);
      final encoded = (await image.toByteData(format: ui.ImageByteFormat.png))!;
      image.dispose();
      picture.dispose();
      final requests = <int>[];
      final artwork = NotificationArtwork(
        maxEntries: 1,
        cacheDirectory: () async => root,
        images: ArtworkImageCache(
          loader: (request) async {
            requests.add(request.id);
            expect(request.size, 256);
            return request.id == 3 ? null : encoded.buffer.asUint8List();
          },
        ),
      );

      Future<Uri?> select(String id) {
        final done = Completer<Uri?>();
        artwork.select(id, done.complete);
        return done.future;
      }

      final first = (await select('1'))!;
      final bytes = await File.fromUri(first).readAsBytes();
      final codec = await ui.instantiateImageCodec(bytes);
      final frame = await codec.getNextFrame();
      expect(frame.image.width, 256);
      expect(frame.image.height, 64);
      frame.image.dispose();
      codec.dispose();
      expect(await select('1'), first);
      expect(await select('2'), isNotNull);
      expect(artwork.uriFor('1'), isNull);
      expect(await File.fromUri(first).exists(), isFalse);
      expect(await select('3'), isNull);
      expect(artwork.uriFor('3'), isNull);
      expect(requests, [1, 2, 3]);
    });
  });
}
