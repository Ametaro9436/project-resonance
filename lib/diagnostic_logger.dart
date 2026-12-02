import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

class DiagnosticLogger {
  static const int _maxFileBytes = 512 * 1024;
  static const int _fileCount = 4;
  static const _logName = 'music_player_diagnostic_v2.log';
  static final _eventPattern = RegExp(r'^[A-Z][A-Z0-9_]{0,79}$');
  static const _numericFields = {
    'positionMs',
    'durationMs',
    'bufferedPositionMs',
    'queueIndex',
    'queueLength',
    'elapsedMs',
    'elapsedUs',
    'eventPositionMs',
    'estimatedPositionMs',
    'estimatedMinusEventPositionMs',
    'playbackEventAgeMs',
    'intervalSincePreviousTickMs',
    'previousPositionMs',
    'queueDelayMs',
    'sampleRate',
    'decoderOutputSampleRate',
    'bitrateKbps',
    'bitsPerSample',
    'storedBitsPerSample',
    'channels',
    'minutes',
    'syncedLines',
  };
  static const _booleanFields = {
    'playing',
    'previousPlaying',
    'publishedPlaying',
    'currentPlaying',
    'loadingTrack',
    'handledCurrentCompletion',
    'sleepTimerActive',
    'foregroundServiceExpected',
    'platformStartConfirmed',
    'platformStopConfirmed',
    'found',
    'timedOut',
    'enabled',
    'shuffleEnabled',
    'sourceChanged',
  };
  static const _processingStates = {
    'idle',
    'loading',
    'buffering',
    'ready',
    'completed',
    'error',
  };
  final _clock = Stopwatch()..start();

  final Future<Directory?> _directoryFuture = _createDirectory();
  Future<void> _pendingWrites = Future<void>.value();

  static Future<Directory?> _createDirectory() async {
    try {
      final cache = await getTemporaryDirectory();
      final directory = Directory('${cache.path}/diagnostics');
      await directory.create(recursive: true);
      return directory;
    } catch (_) {
      debugPrint('Diagnostic log initialization failed');
      return null;
    }
  }

  void log(String event, {Map<String, Object?> fields = const {}}) {
    final record = <String, Object?>{
      'sessionElapsedMs': _clock.elapsedMilliseconds,
      'event': _eventPattern.hasMatch(event) ? event : 'UNKNOWN_EVENT',
      ...safeFields(fields),
    };
    final line = '${jsonEncode(record)}\n';
    _serialize<void>(() => _append(line));
  }

  @visibleForTesting
  static Map<String, Object?> safeFields(Map<String, Object?> fields) {
    final safe = <String, Object?>{};
    for (final MapEntry(:key, :value) in fields.entries) {
      if (_numericFields.contains(key) && value is num && value.isFinite ||
          _booleanFields.contains(key) && value is bool ||
          key == 'processingState' && _processingStates.contains(value)) {
        safe[key] = value;
      }
    }
    return safe;
  }

  Future<T> _serialize<T>(Future<T> Function() operation) {
    final result = _pendingWrites.then((_) => operation());
    _pendingWrites = result.then<void>(
      (_) {},
      onError: (Object error, StackTrace stackTrace) {
        debugPrint('Diagnostic log operation failed');
      },
    );
    return result;
  }

  Future<void> _append(String line) async {
    final directory = await _directoryFuture;
    if (directory == null) return;

    final bytes = utf8.encode(line);
    final current = File('${directory.path}/$_logName');
    final currentLength = await current.exists() ? await current.length() : 0;
    if (currentLength + bytes.length > _maxFileBytes) {
      await _rotate(directory);
    }

    await current.writeAsString(line, mode: FileMode.append, flush: true);
  }

  Future<void> _rotate(Directory directory) async {
    final oldest = File('${directory.path}/$_logName.3');
    if (await oldest.exists()) await oldest.delete();

    for (var index = _fileCount - 2; index >= 0; index--) {
      final source = File(
        '${directory.path}/$_logName'
        '${index == 0 ? '' : '.$index'}',
      );
      if (await source.exists()) {
        await source.rename('${source.path}.${index + 1}');
      }
    }
  }

  Future<List<File>> getLogFiles() {
    return _serialize(() async {
      final directory = await _directoryFuture;
      if (directory == null) {
        throw const FileSystemException('Diagnostic log directory unavailable');
      }

      final files = <File>[];
      for (var index = 0; index < _fileCount; index++) {
        final file = File(
          '${directory.path}/$_logName'
          '${index == 0 ? '' : '.$index'}',
        );
        if (await file.exists()) files.add(file);
      }
      return files;
    });
  }

  Future<void> clear() {
    return _serialize(() async {
      final directory = await _directoryFuture;
      if (directory == null) {
        throw const FileSystemException('Diagnostic log directory unavailable');
      }

      for (var index = 0; index < _fileCount; index++) {
        final file = File(
          '${directory.path}/$_logName'
          '${index == 0 ? '' : '.$index'}',
        );
        if (await file.exists()) await file.delete();
      }
    });
  }

  Future<void> flush() => _pendingWrites;
}
