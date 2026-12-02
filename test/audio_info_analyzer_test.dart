import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:my_music_player/audio_info_analyzer.dart';

void main() {
  test('parses sample rate and bit depth from FLAC STREAMINFO', () async {
    final directory = await Directory.systemTemp.createTemp('flac_info_test');
    final file = File('${directory.path}/sample.flac');
    await file.writeAsBytes(_flacStreamInfo());
    addTearDown(() => directory.delete(recursive: true));

    final analyzer = AudioInfoAnalyzer();
    final request = await analyzer.request(
      songId: 7,
      path: file.path,
      extension: 'flac',
    );
    final result = await request.result;

    expect(result.status, AudioInfoStatus.success);
    expect(result.sampleRate, 96000);
    expect(result.bitsPerSample, 24);
    expect(result.displayText, 'FLAC ・ 24 bit / 96 kHz');
  });

  test('reports formats other than FLAC as unsupported', () async {
    final directory = await Directory.systemTemp.createTemp('audio_info_test');
    final file = File('${directory.path}/sample.mp3');
    await file.writeAsBytes(List<int>.generate(16, (index) => index + 1));
    addTearDown(() => directory.delete(recursive: true));

    final request = await AudioInfoAnalyzer().request(
      songId: 8,
      path: file.path,
      extension: 'MP3',
    );
    final result = await request.result;

    expect(result.status, AudioInfoStatus.unsupported);
    expect(result.displayText, 'MP3 ・ 詳細情報未対応');
  });

  test(
    'manual selection and same-ID MediaItem requests share one analysis',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'audio_info_shared_test',
      );
      final file = File('${directory.path}/sample.flac');
      await file.writeAsBytes([1, 2, 3]);
      addTearDown(() => directory.delete(recursive: true));

      final completer = Completer<AudioInfoResult>();
      var parserCalls = 0;
      final analyzer = AudioInfoAnalyzer(
        parser: (_, extension, _) {
          parserCalls++;
          return completer.future;
        },
      );

      final manualRequest = analyzer.request(
        songId: 9,
        path: file.path,
        extension: 'flac',
      );
      final mediaItemRequest = analyzer.request(
        songId: 9,
        path: file.path,
        extension: 'flac',
      );
      final requests = await Future.wait([manualRequest, mediaItemRequest]);

      expect(parserCalls, 1);
      expect(identical(requests[0].result, requests[1].result), isTrue);
      expect(
        requests.map((request) => request.disposition),
        containsAll([
          AudioInfoRequestDisposition.started,
          AudioInfoRequestDisposition.shared,
        ]),
      );

      const result = AudioInfoResult(
        status: AudioInfoStatus.success,
        extension: 'flac',
        sampleRate: 44100,
        bitsPerSample: 16,
      );
      completer.complete(result);
      expect(await requests[0].result, same(result));

      final cachedRequest = await analyzer.request(
        songId: 9,
        path: file.path,
        extension: 'flac',
      );
      expect(cachedRequest.disposition, AudioInfoRequestDisposition.cached);
      expect(parserCalls, 1);
    },
  );

  test(
    'source changes and library invalidation trigger fresh analysis',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'audio_info_invalidation_test',
      );
      final file = File('${directory.path}/sample.flac');
      await file.writeAsBytes([1]);
      addTearDown(() => directory.delete(recursive: true));

      var parserCalls = 0;
      final analyzer = AudioInfoAnalyzer(
        parser: (_, extension, _) async {
          parserCalls++;
          return AudioInfoResult(
            status: AudioInfoStatus.success,
            extension: extension,
            sampleRate: 44100 + parserCalls,
            bitsPerSample: 16,
          );
        },
      );

      final first = await analyzer.request(
        songId: 10,
        path: file.path,
        extension: 'flac',
      );
      await first.result;

      await file.writeAsBytes(List<int>.filled(128, 2));
      final changedFile = await analyzer.request(
        songId: 10,
        path: file.path,
        extension: 'flac',
      );
      expect(changedFile.identity, isNot(first.identity));
      await changedFile.result;

      analyzer.invalidate();
      final reloadedLibrary = await analyzer.request(
        songId: 10,
        path: file.path,
        extension: 'flac',
      );
      expect(reloadedLibrary.disposition, AudioInfoRequestDisposition.started);
      await reloadedLibrary.result;

      expect(parserCalls, 3);
    },
  );

  test(
    'stale completions are not current and do not replace fresh cache data',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'audio_info_stale_test',
      );
      final file = File('${directory.path}/sample.flac');
      await file.writeAsBytes([1, 2, 3]);
      addTearDown(() => directory.delete(recursive: true));

      final oldResult = Completer<AudioInfoResult>();
      var parserCalls = 0;
      AudioInfoCancellationToken? invalidatedCancellation;
      final analyzer = AudioInfoAnalyzer(
        parser: (_, extension, cancellation) {
          parserCalls++;
          if (parserCalls == 1) {
            invalidatedCancellation = cancellation;
            return oldResult.future;
          }
          return Future.value(
            AudioInfoResult(
              status: AudioInfoStatus.success,
              extension: extension,
              sampleRate: 96000,
              bitsPerSample: 24,
            ),
          );
        },
      );

      final oldRequestId = analyzer.beginRequest();
      final oldRequest = await analyzer.request(
        songId: 11,
        path: file.path,
        extension: 'flac',
      );
      analyzer.invalidate();
      expect(invalidatedCancellation?.isCancelled, isTrue);
      final newRequestId = analyzer.beginRequest();
      final newRequest = await analyzer.request(
        songId: 11,
        path: file.path,
        extension: 'flac',
      );

      expect(analyzer.isCurrentRequest(oldRequestId), isFalse);
      expect(analyzer.isCurrentRequest(newRequestId), isTrue);
      expect((await newRequest.result).sampleRate, 96000);

      oldResult.complete(
        const AudioInfoResult(
          status: AudioInfoStatus.success,
          extension: 'flac',
          sampleRate: 44100,
          bitsPerSample: 16,
        ),
      );
      await expectLater(
        oldRequest.result,
        throwsA(isA<AudioInfoAnalysisCancelledException>()),
      );

      final cached = await analyzer.request(
        songId: 11,
        path: file.path,
        extension: 'flac',
      );
      expect(cached.disposition, AudioInfoRequestDisposition.cached);
      expect((await cached.result).sampleRate, 96000);
    },
  );

  test(
    'timeouts clear the in-flight request so a later retry can run',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'audio_info_timeout_test',
      );
      final file = File('${directory.path}/sample.flac');
      await file.writeAsBytes([1, 2, 3]);
      addTearDown(() => directory.delete(recursive: true));

      final blocked = Completer<AudioInfoResult>();
      var parserCalls = 0;
      AudioInfoCancellationToken? timedOutCancellation;
      final analyzer = AudioInfoAnalyzer(
        timeout: const Duration(milliseconds: 100),
        parser: (_, extension, cancellation) {
          parserCalls++;
          if (parserCalls == 1) {
            timedOutCancellation = cancellation;
            return blocked.future;
          }
          return Future.value(
            AudioInfoResult(
              status: AudioInfoStatus.success,
              extension: extension,
              sampleRate: 48000,
              bitsPerSample: 24,
            ),
          );
        },
      );
      final timedOut = await analyzer.request(
        songId: 12,
        path: file.path,
        extension: 'flac',
      );

      await expectLater(timedOut.result, throwsA(isA<TimeoutException>()));
      expect(timedOutCancellation?.isCancelled, isTrue);
      final retry = await analyzer.request(
        songId: 12,
        path: file.path,
        extension: 'flac',
      );

      expect(retry.disposition, AudioInfoRequestDisposition.started);
      expect((await retry.result).sampleRate, 48000);
      expect(parserCalls, 2);
      blocked.complete(
        const AudioInfoResult(
          status: AudioInfoStatus.success,
          extension: 'flac',
          sampleRate: 44100,
          bitsPerSample: 16,
        ),
      );
    },
  );
}

Uint8List _flacStreamInfo({int sampleRate = 96000, int bitsPerSample = 24}) {
  final bytes = Uint8List(42);
  bytes.setRange(0, 4, [0x66, 0x4C, 0x61, 0x43]);
  bytes[4] = 0x80;
  bytes[7] = 34;

  const streamInfoOffset = 8;
  bytes[streamInfoOffset + 10] = sampleRate >> 12;
  bytes[streamInfoOffset + 11] = (sampleRate >> 4) & 0xFF;
  bytes[streamInfoOffset + 12] =
      ((sampleRate & 0x0F) << 4) | (((bitsPerSample - 1) >> 4) & 0x01);
  bytes[streamInfoOffset + 13] = ((bitsPerSample - 1) & 0x0F) << 4;
  return bytes;
}
