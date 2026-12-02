import 'dart:async';
import 'dart:collection';
import 'dart:io';

import 'audio_format_parser.dart';
import 'audio_info_models.dart';

export 'audio_info_models.dart';

class AudioInfoAnalyzer {
  AudioInfoAnalyzer({
    AudioInfoFileParser? parser,
    this.timeout = const Duration(seconds: 15),
    this.maxCachedResults = 128,
  }) : _parser = parser ?? parseAudioFile,
       assert(timeout > Duration.zero),
       assert(maxCachedResults > 0);

  final AudioInfoFileParser _parser;
  final Duration timeout;
  final int maxCachedResults;

  final LinkedHashMap<_AudioInfoCacheKey, AudioInfoResult> _cache =
      LinkedHashMap<_AudioInfoCacheKey, AudioInfoResult>();
  final Map<_AudioInfoCacheKey, _InFlightAnalysis> _inFlight =
      <_AudioInfoCacheKey, _InFlightAnalysis>{};

  int _generation = 0;
  int _latestRequestId = 0;

  int get generation => _generation;

  int beginRequest() => ++_latestRequestId;

  bool isCurrentRequest(int requestId) => requestId == _latestRequestId;

  void invalidate() {
    _generation++;
    _latestRequestId++;
    _cache.clear();
    for (final analysis in _inFlight.values) {
      analysis.cancellation.cancel();
    }
    _inFlight.clear();
  }

  Future<AudioInfoRequest> request({
    required int songId,
    required String path,
    required String extension,
  }) async {
    final normalizedExtension = extension.toLowerCase();
    final file = File(path);
    final stat = await file.stat().timeout(timeout);
    if (stat.type != FileSystemEntityType.file) {
      throw FileSystemException('Audio source is not a file', path);
    }

    final identity = AudioInfoSourceIdentity(
      songId: songId,
      path: path,
      extension: normalizedExtension,
      fileSize: stat.size,
      modifiedMicroseconds: stat.modified.microsecondsSinceEpoch,
    );
    final key = _AudioInfoCacheKey(identity, _generation);
    final cached = _cache.remove(key);
    if (cached != null) {
      _cache[key] = cached;
      return AudioInfoRequest(
        identity: identity,
        disposition: AudioInfoRequestDisposition.cached,
        result: Future<AudioInfoResult>.value(cached),
      );
    }

    final pending = _inFlight[key];
    if (pending != null) {
      return AudioInfoRequest(
        identity: identity,
        disposition: AudioInfoRequestDisposition.shared,
        result: pending.future,
      );
    }

    final generation = _generation;
    final cancellation = AudioInfoCancellationToken();
    late final Future<AudioInfoResult> future;
    future =
        Future<AudioInfoResult>.sync(() async {
          cancellation.check();
          final result = await _parser(path, normalizedExtension, cancellation);
          cancellation.check();
          final finalStat = await file.stat();
          cancellation.check();
          if (!identity.matches(finalStat)) {
            throw const AudioInfoSourceChangedException();
          }
          if (generation == _generation &&
              result.status != AudioInfoStatus.failure) {
            _store(key, result);
          }
          return result;
        }).timeout(
          timeout,
          onTimeout: () {
            cancellation.cancel();
            throw TimeoutException(
              'Audio metadata analysis timed out',
              timeout,
            );
          },
        );
    final analysis = _InFlightAnalysis(future, cancellation);
    _inFlight[key] = analysis;
    future.then<void>(
      (_) => _removeInFlight(key, analysis),
      onError: (Object error, StackTrace stackTrace) {
        _removeInFlight(key, analysis);
      },
    );

    return AudioInfoRequest(
      identity: identity,
      disposition: AudioInfoRequestDisposition.started,
      result: future,
    );
  }

  void _store(_AudioInfoCacheKey key, AudioInfoResult result) {
    _cache.remove(key);
    _cache[key] = result;
    while (_cache.length > maxCachedResults) {
      _cache.remove(_cache.keys.first);
    }
  }

  void _removeInFlight(_AudioInfoCacheKey key, _InFlightAnalysis analysis) {
    if (identical(_inFlight[key], analysis)) _inFlight.remove(key);
  }
}

class _InFlightAnalysis {
  const _InFlightAnalysis(this.future, this.cancellation);

  final Future<AudioInfoResult> future;
  final AudioInfoCancellationToken cancellation;
}

class _AudioInfoCacheKey {
  const _AudioInfoCacheKey(this.identity, this.generation);

  final AudioInfoSourceIdentity identity;
  final int generation;

  @override
  bool operator ==(Object other) {
    return other is _AudioInfoCacheKey &&
        other.identity == identity &&
        other.generation == generation;
  }

  @override
  int get hashCode => Object.hash(identity, generation);
}
