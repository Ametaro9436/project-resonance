import 'dart:async';
import 'dart:math';
import 'dart:convert';
import 'dart:io';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:audio_service/audio_service.dart';
import 'package:audio_session/audio_session.dart';
import 'package:just_audio/just_audio.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

import 'local_music_library.dart';
import 'diagnostic_logger.dart';
import 'notification_artwork.dart';

bool shouldIgnoreExternalPlay({
  required bool playing,
  required ProcessingState processingState,
}) =>
    playing &&
    processingState != ProcessingState.idle &&
    processingState != ProcessingState.completed;

bool shouldIgnoreExternalPause({
  required bool playing,
  required bool loadingTrack,
}) => !playing && !loadingTrack;

class MusicAudioHandler extends BaseAudioHandler {
  static const bool androidStopForegroundOnPause = false;

  final AudioPlayer _player = AudioPlayer();
  final DiagnosticLogger _diagnosticLogger = DiagnosticLogger();
  final NotificationArtwork? _artwork = !kIsWeb && Platform.isAndroid
      ? NotificationArtwork()
      : null;
  final List<StreamSubscription<dynamic>> _subscriptions = [];
  final Stopwatch _diagnosticClock = Stopwatch()..start();
  final Random _random = Random();

  int? _publishedArtworkRevision;
  List<MediaItem> _queue = [];
  List<MediaItem>? _queueBeforeShuffle;
  final Map<String, String> _filePaths = {};
  int _queueIndex = 0;
  bool _shuffleEnabled = false;
  AudioServiceRepeatMode _repeatMode = AudioServiceRepeatMode.all;
  bool _loadingTrack = false;
  bool _handledCurrentCompletion = false;
  bool _sleepTimerActive = false;
  Timer? _sleepTimer;
  Timer? _positionLogTimer;
  Future<void> _commandQueue = Future<void>.value();
  int _transitionGeneration = 0;
  Duration? _pendingSeek;
  String _pendingSeekSource = 'unknown';
  int _pendingSeekGeneration = 0;
  bool _seekDrainRunning = false;
  final List<Completer<void>> _seekCompleters = [];
  PlaybackEvent? _lastPlaybackEvent;
  DateTime? _lastPlaybackEventReceivedAt;
  Duration? _lastPlaybackEventReceivedElapsed;
  Duration? _lastPlaybackEventLoggedElapsed;
  ProcessingState? _lastLoggedPlaybackProcessingState;
  Duration? _lastDiagnosticPositionTickElapsed;
  String _lastCommandSource = 'unknown';
  String _foregroundServiceStartSource = 'unknown';
  bool _foregroundServiceExpected = false;

  MusicAudioHandler() {
    _diagnosticLogger.log('AUDIO_HANDLER_CREATED');
    _publishCustomState();
    _listenToPlayer();
    _startPositionLogTimer();
    Timer.periodic(const Duration(seconds: 5), (_) { if (_player.playing) unawaited(saveResume()); });
    unawaited(_observeAudioSession());
  }

  static const _resumeKey = 'playback_resume_v1';
  bool _restoreAttempted = false;
  bool _restoring = false;
  bool _resumeValid = false;
  Future<void> _resumeWrites = Future<void>.value();

  AudioPlayer get player => _player;

  Future<void> saveResume() {
    if (_restoring || !_resumeValid || _loadingTrack || _currentItem == null ||
        _player.processingState == ProcessingState.idle) return Future<void>.value();
    final path = _filePaths[_currentItem!.id];
    if (path == null) return Future<void>.value();
    final snapshot = jsonEncode({
      'current': path,
      'queue': _queue.map((item) => _filePaths[item.id]).whereType<String>().toList(),
      'original': _queueBeforeShuffle?.map((item) => _filePaths[item.id]).whereType<String>().toList(),
      'position': _player.position.inMilliseconds,
      'shuffle': _shuffleEnabled,
      'repeat': _repeatMode.name,
    });
    _resumeWrites = _resumeWrites.then((_) async {
      try {
        final prefs = await SharedPreferences.getInstance();
        if (!await prefs.setString(_resumeKey, snapshot)) {
          throw StateError('Resume write failed');
        }
      } catch (error) {
        _diagnosticLogger.log('RESUME_SAVE_FAILED', fields: {'errorType': error.runtimeType.toString()});
      }
    });
    return _resumeWrites;
  }

  Future<void> restoreResume(List<Map<String, dynamic>> library) => _serialize(() async {
    if (_restoreAttempted) return;
    _restoreAttempted = true;
    if (_queue.isNotEmpty || _player.playing) return;
    _restoring = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_resumeKey);
      if (raw == null) return;
      final data = jsonDecode(raw);
      if (data is! Map || data['queue'] is! List || data['current'] is! String) return;
      final byPath = <String, Map<String, dynamic>>{
        for (final row in library) if (row['path'] is String) row['path'] as String: row,
      };
      final paths = <String, String>{};
      Future<List<MediaItem>> resolve(List values) async {
        final result = <MediaItem>[];
        for (final path in values) {
          if (path is! String || !byPath.containsKey(path)) continue;
          if (!const LocalMusicLibrary().isInMusicFolder(path)) continue;
          if (!await File(path).exists()) continue;
          final item = _mediaItemFromMap(byPath[path]!);
          paths[item.id] = path;
          result.add(item);
        }
        return result;
      }
      final items = await resolve(data['queue'] as List);
      final index = items.indexWhere((item) => paths[item.id] == data['current']);
      if (index < 0) return;
      final original = data['original'] is List ? await resolve(data['original'] as List) : <MediaItem>[];
      _queue = items;
      _filePaths..clear()..addAll(paths);
      _queueBeforeShuffle = original.isEmpty ? null : original;
      _shuffleEnabled = data['shuffle'] == true && _queueBeforeShuffle != null;
      _repeatMode = data['repeat'] == 'one' ? AudioServiceRepeatMode.one :
          data['repeat'] == 'none' ? AudioServiceRepeatMode.none : AudioServiceRepeatMode.all;
      _publishQueue();
      await _loadQueueIndex(index, source: 'resumeRestore', autoplay: false);
      final position = data['position'];
      final duration = _player.duration;
      if (position is int && position > 0 && duration != null) {
        await _player.seek(Duration(milliseconds: min(position, max(0, duration.inMilliseconds - 1))));
      }
      _diagnosticLogger.log('RESUME_RESTORED', fields: {'queueLength': _queue.length, 'positionMs': _player.position.inMilliseconds});
    } catch (error) {
      _resumeValid = false;
      await _player.stop();
      _queue = [];
      _queueBeforeShuffle = null;
      _filePaths.clear();
      _queueIndex = 0;
      _shuffleEnabled = false;
      queue.add([]);
      _artwork?.select(null, (_) {});
      mediaItem.add(null);
      _publishPlaybackState();
      _diagnosticLogger.log('RESUME_RESTORE_FAILED', fields: {'errorType': error.runtimeType.toString()});
    } finally {
      _restoring = false;
    }
  });

  void _startPositionLogTimer() {
    if (_positionLogTimer?.isActive ?? false) return;
    _positionLogTimer = Timer.periodic(
      const Duration(seconds: 30),
      _recordPeriodicPosition,
    );
  }

  void _listenToPlayer() {
    _subscriptions.add(
      _player.playerStateStream.listen(
        _onPlayerState,
        onError: (Object error) {
          _diagnosticLogger.log(
            'PLAYER_STATE_STREAM_FAILURE',
            fields: {'errorType': error.runtimeType.toString()},
          );
        },
      ),
    );
    _subscriptions.add(
      _player.errorStream.listen(
        (error) {
          _diagnosticLogger.log(
            'PLAYER_ERROR',
            fields: {
              'code': error.code,
              'message': error.message,
              'index': error.index,
              'songId': _currentItem?.id,
            },
          );
          _publishPlaybackState(
            processingState: AudioProcessingState.error,
            errorCode: error.code,
            errorMessage: error.message,
          );
        },
        onError: (Object error) {
          _diagnosticLogger.log(
            'PLAYER_ERROR_STREAM_FAILURE',
            fields: {'errorType': error.runtimeType.toString()},
          );
        },
      ),
    );
    _subscriptions.add(
      _player.positionDiscontinuityStream.listen((event) {
        _diagnosticLogger.log(
          'POSITION_DISCONTINUITY',
          fields: {
            'reason': event.reason.name,
            'previousPositionMs':
                event.previousEvent.updatePosition.inMilliseconds,
            'positionMs': event.event.updatePosition.inMilliseconds,
            'durationMs': event.event.duration?.inMilliseconds,
            'processingState': event.event.processingState.name,
            'playing': _player.playing,
            'songId': _currentItem?.id,
          },
        );
        _publishPlaybackState();
      }),
    );
    _subscriptions.add(
      _player.playbackEventStream.listen(
        _onPlaybackEvent,
        onError: (Object error) {
          _diagnosticLogger.log(
            'PLAYBACK_EVENT_STREAM_FAILURE',
            fields: {'errorType': error.runtimeType.toString()},
          );
        },
      ),
    );
  }

  MediaItem? get _currentItem => _queue.isEmpty || _queueIndex >= _queue.length
      ? null
      : _queue[_queueIndex];

  Future<T> _serialize<T>(Future<T> Function() operation) {
    final completer = Completer<T>();
    _commandQueue = _commandQueue.then((_) async {
      try {
        completer.complete(await operation());
      } catch (error, stackTrace) {
        completer.completeError(error, stackTrace);
      }
    });
    return completer.future;
  }

  Future<T> _runCommand<T>(
    String source,
    String event,
    Future<T> Function() operation,
  ) {
    final requestedAt = DateTime.now();
    final requestedElapsed = _diagnosticClock.elapsed;
    _diagnosticLogger.log(
      event,
      fields: {
        'source': source,
        'requestedAt': requestedAt.toIso8601String(),
        'playing': _player.playing,
        'processingState': _player.processingState.name,
        'songId': _currentItem?.id,
        'queueIndex': _queueIndex,
        'queueLength': _queue.length,
      },
    );
    return _serialize(() async {
      _lastCommandSource = source;
      _diagnosticLogger.log(
        'HANDLER_COMMAND_STARTED',
        fields: {
          'source': source,
          'requestEvent': event,
          'requestedAt': requestedAt.toIso8601String(),
          'queueDelayMs':
              (_diagnosticClock.elapsed - requestedElapsed).inMilliseconds,
          'playingAtStart': _player.playing,
          'processingStateAtStart': _player.processingState.name,
          'songId': _currentItem?.id,
          'queueIndex': _queueIndex,
          'queueLength': _queue.length,
        },
      );
      return operation();
    });
  }

  Future<T> _runTransition<T>(
    String source,
    String event,
    Future<T> Function() operation,
  ) {
    _transitionGeneration++;
    return _runCommand(source, event, operation);
  }

  @override
  Future<void> click([MediaButton button = MediaButton.media]) {
    _diagnosticLogger.log('MEDIA_BUTTON_CLICK', fields: {
      'button': button.name,
      'playing': _player.playing,
      'publishedPlaying': playbackState.valueOrNull?.playing,
      'loadingTrack': _loadingTrack,
      'elapsedUs': _diagnosticClock.elapsedMicroseconds,
    });
    // Preserve the published-state toggle independently of explicit commands.
    if (button == MediaButton.media) {
      return playbackState.valueOrNull?.playing == true
          ? _requestExternalPause()
          : _requestExternalPlay();
    }
    return super.click(button);
  }

  @override
  Future<void> play() {
    final state = _player.playerState;
    if (shouldIgnoreExternalPlay(
      playing: state.playing,
      processingState: state.processingState,
    )) {
      _diagnosticLogger.log('HANDLER_REDUNDANT_PLAY_IGNORED', fields: {
        'source': 'externalMediaSession',
        'processingState': state.processingState.name,
      });
      return Future<void>.value();
    }
    return _requestExternalPlay();
  }

  Future<void> _requestExternalPlay() => _runTransition(
    'externalMediaSession',
    'HANDLER_PLAY_REQUESTED',
    () => _playCurrent(source: 'externalMediaSession'),
  );

  @override
  Future<void> pause() {
    if (shouldIgnoreExternalPause(
      playing: _player.playing,
      loadingTrack: _loadingTrack,
    )) {
      _diagnosticLogger.log('HANDLER_REDUNDANT_PAUSE_IGNORED', fields: {
        'source': 'externalMediaSession',
        'processingState': _player.processingState.name,
      });
      return Future<void>.value();
    }
    return _requestExternalPause();
  }

  Future<void> _requestExternalPause() => _runCommand(
    'externalMediaSession',
    'HANDLER_PAUSE_REQUESTED',
    () => _pauseCurrent(source: 'externalMediaSession'),
  );

  @override
  Future<void> stop() => _runTransition(
    'externalMediaSession',
    'HANDLER_STOP_REQUESTED',
    _stopCurrent,
  );

  @override
  Future<void> seek(Duration position) =>
      _seek(position, 'externalMediaSession');

  @override
  Future<void> skipToNext() {
    return _runTransition(
      'externalMediaSession',
      'HANDLER_SKIP_NEXT_REQUESTED',
      () => _skipToIndex(_queueIndex + 1, source: 'externalMediaSession'),
    );
  }

  @override
  Future<void> skipToPrevious() {
    return _runTransition(
      'externalMediaSession',
      'HANDLER_SKIP_PREVIOUS_REQUESTED',
      () => _skipToIndex(_queueIndex - 1, source: 'externalMediaSession'),
    );
  }

  @override
  Future<void> skipToQueueItem(int index) => _runTransition(
    'externalMediaSession',
    'HANDLER_SKIP_TO_QUEUE_ITEM_REQUESTED',
    () => _skipToIndex(index, source: 'externalMediaSession'),
  );

  @override
  Future<void> updateQueue(List<MediaItem> queue) => _runTransition(
    'externalMediaSession',
    'HANDLER_QUEUE_UPDATE_REQUESTED',
    () async {
      final currentId = _currentItem?.id;
      _queue = List<MediaItem>.from(queue);
      _publishQueue();
      _queueIndex = currentId == null
          ? -1
          : _queue.indexWhere((item) => item.id == currentId);
      if (_queueIndex < 0) _queueIndex = 0;
      _publishPlaybackState();
    },
  );

  @override
  Future<void> setShuffleMode(AudioServiceShuffleMode shuffleMode) =>
      _runCommand(
        'externalMediaSession',
        'HANDLER_SHUFFLE_REQUESTED',
        () async {
          await _setShuffleMode(shuffleMode == AudioServiceShuffleMode.all);
        },
      );

  @override
  Future<void> onNotificationDeleted() => _runTransition(
    'notification',
    'HANDLER_NOTIFICATION_DELETED',
    _stopCurrent,
  );

  @override
  Future<void> onTaskRemoved() async {
    _diagnosticLogger.log(
      'AUDIO_SERVICE_TASK_REMOVED',
      fields: {
        'playing': _player.playing,
        'processingState': _player.processingState.name,
      },
    );
    if (!_player.playing) await stop();
  }

  @override
  Future<dynamic> customAction(
    String name, [
    Map<String, dynamic>? extras,
  ]) async {
    switch (name) {
      case 'addToQueue':
        return _runCommand('appQueue', 'HANDLER_QUEUE_ADD_REQUESTED', () async {
          final raw = extras?['items'];
          if (raw is! List) throw ArgumentError('items');
          final seen = _queue.map((item) => item.id).toSet();
          final additions = <MediaItem>[];
          final paths = <String, String>{};
          for (final entry in raw) {
            if (entry is! Map) continue;
            final item = _mediaItemFromMap(entry);
            final path = _stringValue(entry['path']);
            if (path == null || !const LocalMusicLibrary().isInMusicFolder(path) || !seen.add(item.id)) continue;
            additions.add(item);
            paths[item.id] = path;
          }
          if (additions.isEmpty) return 0;
          final wasEmpty = _queue.isEmpty;
          final next = extras?['next'] == true;
          final index = wasEmpty ? 0 : next ? _queueIndex + 1 : _queue.length;
          _filePaths.addAll(paths);
          _queue = List<MediaItem>.from(_queue)..insertAll(index, additions);
          if (_shuffleEnabled && _queueBeforeShuffle != null) {
            final original = _queueBeforeShuffle!;
            final currentId = _currentItem?.id;
            final originalIndex = original.indexWhere((item) => item.id == currentId);
            original.insertAll(next && originalIndex >= 0 ? originalIndex + 1 : original.length, additions);
          }
          _publishQueue();
          if (wasEmpty) {
            await _loadQueueIndex(0, source: 'appQueueAdd', autoplay: false);
          } else {
            _publishPlaybackState();
            await saveResume();
          }
          return additions.length;
        });
      case 'editQueue':
        return _runCommand('appQueue', 'HANDLER_QUEUE_EDIT_REQUESTED', () async {
          final expected = extras?['expected'];
          final from = extras?['from'];
          final to = extras?['to'];
          if (expected is! List || from is! int || from < 0 ||
              from >= _queue.length || from == _queueIndex ||
              _loadingTrack || expected.length != _queue.length) return false;
          for (var i = 0; i < _queue.length; i++) {
            if (expected[i] != _queue[i].id) return false;
          }
          if (to != null && (to is! int || to < 0 || to >= _queue.length)) return false;
          final current = _currentItem;
          if (current == null) return false;
          final next = List<MediaItem>.from(_queue);
          final moved = next.removeAt(from);
          if (to is int) next.insert(to, moved);
          final newIndex = next.indexWhere((item) => identical(item, current));
          if (newIndex < 0) return false;
          _queue = next;
          _queueIndex = newIndex;
          if (_shuffleEnabled) {
            if (to is int) {
              _queueBeforeShuffle = List<MediaItem>.from(next);
            } else {
              _queueBeforeShuffle?.removeWhere((item) => item.id == moved.id);
            }
          }
          if (to == null && !next.any((item) => item.id == moved.id)) {
            _filePaths.remove(moved.id);
          }
          _publishQueue();
          _publishPlaybackState();
          await saveResume();
          return true;
        });
      case 'selectQueueAndPlay':
        return _runTransition(
          _stringValue(extras?['source']) ?? 'app',
          'HANDLER_QUEUE_SELECTION_REQUESTED',
          () => _selectQueueAndPlay(extras),
        );
      case 'togglePlayback':
        final source = _stringValue(extras?['source']) ?? 'app';
        return _runTransition(
          source,
          'HANDLER_TOGGLE_REQUESTED',
          () => _togglePlayback(source: source, callback: extras),
        );
      case 'skipToNext':
        final source = _stringValue(extras?['source']) ?? 'app';
            return _runTransition(
          source,
          'HANDLER_SKIP_NEXT_REQUESTED',
          () => _skipToIndex(_queueIndex + 1, source: source),
        );
      case 'skipToPrevious':
        final source = _stringValue(extras?['source']) ?? 'app';
            return _runTransition(
          source,
          'HANDLER_SKIP_PREVIOUS_REQUESTED',
          () => _skipToIndex(_queueIndex - 1, source: source),
        );
      case 'skipToIndex':
        final index = extras?['index'];
        if (index is! int) throw ArgumentError.value(index, 'index');
        final source = _stringValue(extras?['source']) ?? 'app';
        return _runTransition(
          source,
          'HANDLER_SKIP_TO_INDEX_REQUESTED',
          () => _skipToIndex(index, source: source),
        );
      case 'seek':
        final positionMs = extras?['positionMs'];
        if (positionMs is! int) {
          throw ArgumentError.value(positionMs, 'positionMs');
        }
        return _seek(
          Duration(milliseconds: positionMs),
          _stringValue(extras?['source']) ?? 'app',
        );
      case 'toggleShuffle':
        return _runCommand(
          _stringValue(extras?['source']) ?? 'nowPlaying',
          'HANDLER_SHUFFLE_REQUESTED',
          () => _setShuffleMode(!_shuffleEnabled),
        );
      case 'setSleepTimer':
        final minutes = extras?['minutes'];
        if (minutes is! int || minutes < 0) {
          throw ArgumentError.value(minutes, 'minutes');
        }
        return _runCommand(
          'sleepTimerDialog',
          'HANDLER_SLEEP_TIMER_SET_REQUESTED',
          () async => _setSleepTimer(minutes),
        );
      case 'clearSleepTimer':
        return _runCommand(
          'sleepTimerDialog',
          'HANDLER_SLEEP_TIMER_CLEAR_REQUESTED',
          () async => _setSleepTimer(0),
        );
      case 'diagnosticLog':
        final event = _stringValue(extras?['event']);
        if (event == null) throw ArgumentError.value(extras?['event'], 'event');
        _diagnosticLogger.log(
          event,
          fields: _mapValue(extras?['fields']) ?? const {},
        );
        return null;
      case 'recordPlayerSnapshot':
        final event = _stringValue(extras?['event']);
        if (event == null) throw ArgumentError.value(extras?['event'], 'event');
        _recordPlayerSnapshot(
          event,
          extraFields: _mapValue(extras?['fields']) ?? const {},
        );
        return null;
      case 'getDiagnosticLogPaths':
        final files = await _diagnosticLogger.getLogFiles();
        return files.map((file) => file.path).toList();
      case 'clearDiagnosticLogs':
        await _diagnosticLogger.clear();
        _diagnosticLogger.log('DIAGNOSTIC_LOGS_CLEARED');
        return null;
      case 'flushDiagnosticLogs':
        await _diagnosticLogger.flush();
        return null;
      default:
        return super.customAction(name, extras);
    }
  }

  Future<void> _selectQueueAndPlay(Map<String, dynamic>? extras) async {
    final rawQueue = extras?['queue'];
    if (rawQueue is! List) throw ArgumentError.value(rawQueue, 'queue');
    final selectedId = _stringValue(extras?['selectedId']);
    if (selectedId == null) {
      throw ArgumentError.value(extras?['selectedId'], 'selectedId');
    }

    final items = <MediaItem>[];
    final paths = <String, String>{};
    for (final rawItem in rawQueue) {
      if (rawItem is! Map) throw ArgumentError.value(rawItem, 'queue item');
      final item = _mediaItemFromMap(rawItem);
      final path = _stringValue(rawItem['path']);
      if (path == null || !const LocalMusicLibrary().isInMusicFolder(path)) {
        throw ArgumentError.value(rawItem['path'], 'path');
      }
      items.add(item);
      paths[item.id] = path;
    }

    final selectedIndex = items.indexWhere((item) => item.id == selectedId);
    if (items.isEmpty || selectedIndex < 0) {
      _diagnosticLogger.log(
        'PLAY_SONG_REJECTED',
        fields: {
          'reason': items.isEmpty ? 'emptyQueue' : 'songNotInQueue',
          'songId': selectedId,
        },
      );
      return;
    }

    _queueBeforeShuffle = null;
    _shuffleEnabled = false;
    _queue = items;
    _filePaths
      ..clear()
      ..addAll(paths);
    _publishQueue();
    _diagnosticLogger.log(
      'PLAY_SONG_START',
      fields: {
        'songId': selectedId,
        'queueIndex': selectedIndex,
        'queueLength': _queue.length,
      },
    );
    await _loadQueueIndex(selectedIndex, source: _lastCommandSource);
  }

  MediaItem _withArtwork(MediaItem item) {
    final artwork = _artwork;
    if (artwork == null) return item;
    final uri = artwork.uriFor(item.id);
    return item.artUri == uri ? item : item.copyWith(artUri: uri);
  }

  void _publishQueue() {
    _publishedArtworkRevision = _artwork?.cacheRevision;
    queue.add(List<MediaItem>.unmodifiable(
      _artwork == null ? _queue : _queue.map(_withArtwork),
    ));
  }

  void _publishTrack(MediaItem item) {
    // Clear the previous track immediately, before any file I/O.
    final artwork = _artwork;
    mediaItem.add(artwork == null ? item : item.copyWith(artUri: null));
    artwork?.select(item.id, (uri) {
      final current = mediaItem.valueOrNull;
      if (current == null || current.id != item.id) return;
      if (current.artUri != uri) mediaItem.add(current.copyWith(artUri: uri));
      if (_publishedArtworkRevision != artwork.cacheRevision) _publishQueue();
    });
  }

  MediaItem _mediaItemFromMap(Map rawItem) {
    final id = _stringValue(rawItem['id']);
    final title = _stringValue(rawItem['title']);
    if (id == null || title == null) {
      throw ArgumentError.value(rawItem, 'queue item');
    }

    final durationMs = rawItem['durationMs'];
    return MediaItem(
      id: id,
      title: title,
      artist: _stringValue(rawItem['artist']),
      album: _stringValue(rawItem['album']),
      duration: durationMs is int && durationMs > 0
          ? Duration(milliseconds: durationMs)
          : null,
    );
  }

  Future<void> _togglePlayback({
    required String source,
    Map<String, dynamic>? callback,
  }) async {
    _diagnosticLogger.log(
      'PLAYBACK_BUTTON_CALLBACK',
      fields: {
        'source': source,
        'callbackAt': _stringValue(callback?['callbackAt']),
        'triggerClass': _stringValue(callback?['triggerClass']),
        'accessibilityPossible': callback?['accessibilityPossible'],
        'pointerKind': _stringValue(callback?['pointerKind']),
        'pointerUpAgeMs': callback?['pointerUpAgeMs'],
        'playing': _player.playing,
        'processingState': _player.processingState.name,
      },
    );
    if (_loadingTrack) return;
    if (_player.playing) {
      await _pauseCurrent(source: source, callback: callback);
    } else {
      await _playCurrent(source: source);
    }
  }

  Future<void> _playCurrent({required String source}) async {
    if (_currentItem == null && _queue.isEmpty) {
      _diagnosticLogger.log(
        'PLAY_REQUEST_REJECTED',
        fields: {'reason': 'emptyQueue'},
      );
      return;
    }

    if (_queue.isEmpty && _currentItem != null) {
      _queue = [_currentItem!];
      _filePaths.putIfAbsent(_currentItem!.id, () => '');
      _publishQueue();
    }

    if (_player.processingState == ProcessingState.completed) {
      await _player.seek(Duration.zero);
    } else if (_player.processingState == ProcessingState.idle) {
      final path = _filePaths[_currentItem!.id];
      if (path == null || path.isEmpty) return;
      await _loadQueueIndex(_queueIndex, source: source, autoplay: false);
    }

    _foregroundServiceStartSource = source;
    _diagnosticLogger.log(
      'PLAY_REQUESTED',
      fields: {
        'source': source,
        'songId': _currentItem?.id,
        'queueIndex': _queueIndex,
      },
    );
    _startPositionLogTimer();
    _startPlayer(source);
  }

  Future<void> _pauseCurrent({
    required String source,
    Map<String, dynamic>? callback,
  }) async {
    _recordPlayerSnapshot(
      'PAUSE_REQUESTED',
      extraFields: {
        'source': source,
        'triggerClass': _stringValue(callback?['triggerClass']),
        'accessibilityPossible': callback?['accessibilityPossible'],
        'pointerKind': _stringValue(callback?['pointerKind']),
        'pointerUpAgeMs': callback?['pointerUpAgeMs'],
        'operationOrigin': source == 'externalMediaSession'
            ? 'externalOrSystem'
            : 'app',
      },
    );
    await _player.pause();
    unawaited(saveResume());
    _recordPlayerSnapshot(
      'PAUSE_FUTURE_COMPLETED',
      extraFields: {'source': source},
    );
  }

  Future<void> _stopCurrent() async {
    _diagnosticLogger.log(
      'FOREGROUND_SERVICE_STOP_REQUESTED',
      fields: {
        'source': _lastCommandSource,
        'playing': _player.playing,
        'processingState': _player.processingState.name,
      },
    );
    await saveResume();
    await _player.stop();
    _positionLogTimer?.cancel();
    _positionLogTimer = null;
    _handledCurrentCompletion = true;
    _publishPlaybackState(processingState: AudioProcessingState.idle);
    _recordPlayerSnapshot('AUDIO_SERVICE_STOPPED');
  }

  Future<void> _startPlayer(String source) async {
    unawaited(
      _player.play().then<void>(
        (_) {
          _diagnosticLogger.log(
            'PLAY_FUTURE_COMPLETED',
            fields: {
              'source': source,
              'songId': _currentItem?.id,
              'meansPlaybackStarted': false,
              'playing': _player.playing,
              'processingState': _player.processingState.name,
            },
          );
        },
        onError: (Object error, StackTrace stackTrace) {
          _diagnosticLogger.log(
            'PLAY_FUTURE_ERROR',
            fields: {
              'source': source,
              'songId': _currentItem?.id,
              'errorType': error.runtimeType.toString(),
              'message': '$error',
            },
          );
        },
      ),
    );
  }

  Future<void> _skipToIndex(int index, {required String source}) async {
    if (_queue.isEmpty) return;
    final safeIndex = (index + _queue.length) % _queue.length;
    final wasPlaying = _player.playing;
    await _loadQueueIndex(safeIndex, source: source, autoplay: wasPlaying);
  }

  Future<void> _skipToIndexWithGeneration(
    int index, {
    required String source,
    required int expectedGeneration,
  }) async {
    if (expectedGeneration != _transitionGeneration || _queue.isEmpty) return;
    final safeIndex = (index + _queue.length) % _queue.length;
    await _loadQueueIndex(
      safeIndex,
      source: source,
      expectedTransitionGeneration: expectedGeneration,
    );
  }

  Future<void> _loadQueueIndex(
    int index, {
    required String source,
    bool autoplay = true,
    int? expectedTransitionGeneration,
  }) async {
    if (_queue.isEmpty || index < 0 || index >= _queue.length) return;

    final item = _queue[index];
    final path = _filePaths[item.id];
    if (path == null || !const LocalMusicLibrary().isInMusicFolder(path)) {
      throw StateError(
        'No local audio path is registered for media item ${item.id}.',
      );
    }

    _resumeValid = false;
    _handledCurrentCompletion = true;
    _loadingTrack = true;
    _queueIndex = index;
    _publishTrack(item);
    _publishPlaybackState(processingState: AudioProcessingState.loading);
    _diagnosticLogger.log(
      'SET_AUDIO_SOURCE_START',
      fields: {
        'source': source,
        'songId': item.id,
        'queueIndex': index,
        'queueLength': _queue.length,
      },
    );

    try {
      await _player.setAudioSource(AudioSource.file(path, tag: item));
      final duration = _player.duration;
      if (duration != null && duration != item.duration) {
        final updatedItem = item.copyWith(duration: duration);
        _queue[index] = updatedItem;
        mediaItem.add(updatedItem.copyWith(artUri: mediaItem.valueOrNull?.artUri));
        _publishQueue();
      }
      _diagnosticLogger.log(
        'SET_AUDIO_SOURCE_COMPLETED',
        fields: {
          'source': source,
          'songId': item.id,
          'durationMs': duration?.inMilliseconds,
          'processingState': _player.processingState.name,
        },
      );
      if (expectedTransitionGeneration != null &&
          expectedTransitionGeneration != _transitionGeneration) {
        _diagnosticLogger.log(
          'AUTO_ADVANCE_SUPERSEDED',
          fields: {
            'expectedGeneration': expectedTransitionGeneration,
            'currentGeneration': _transitionGeneration,
            'songId': item.id,
          },
        );
        return;
      }
      _handledCurrentCompletion = false;
      _resumeValid = true;
    } catch (error) {
      _diagnosticLogger.log(
        'PLAY_SONG_ERROR',
        fields: {
          'source': source,
          'songId': item.id,
          'errorType': error.runtimeType.toString(),
          'message': '$error',
        },
      );
      _publishPlaybackState(
        processingState: AudioProcessingState.error,
        errorMessage: '$error',
      );
      rethrow;
    } finally {
      _loadingTrack = false;
      _publishPlaybackState();
    }

    unawaited(saveResume());
    if (autoplay) {
      _startPositionLogTimer();
      _foregroundServiceStartSource = source;
      _diagnosticLogger.log(
        'PLAY_REQUESTED',
        fields: {'source': source, 'songId': item.id, 'queueIndex': index},
      );
      _startPlayer(source);
    }
  }

  Future<void> _seek(Duration position, String source) {
    _transitionGeneration++;
    _diagnosticLogger.log(
      'HANDLER_SEEK_REQUESTED',
      fields: {
        'source': source,
        'positionMs': position.inMilliseconds,
        'songId': _currentItem?.id,
      },
    );
    _pendingSeek = position;
    _pendingSeekSource = source;
    _pendingSeekGeneration = _transitionGeneration;
    final completer = Completer<void>();
    _seekCompleters.add(completer);
    if (!_seekDrainRunning) unawaited(_drainSeeks());
    return completer.future;
  }

  Future<void> _drainSeeks() async {
    _seekDrainRunning = true;
    Object? failure;
    StackTrace? failureStackTrace;
    try {
      while (_pendingSeek != null) {
        final position = _pendingSeek!;
        final source = _pendingSeekSource;
        final expectedGeneration = _pendingSeekGeneration;
        _pendingSeek = null;
        if (expectedGeneration != _transitionGeneration) {
          _diagnosticLogger.log(
            'HANDLER_SEEK_SUPERSEDED',
            fields: {
              'source': source,
              'expectedGeneration': expectedGeneration,
              'currentGeneration': _transitionGeneration,
            },
          );
          continue;
        }
        try {
          await _runCommand(source, 'HANDLER_SEEK_SERIALIZED', () async {
            if (expectedGeneration != _transitionGeneration) {
              _diagnosticLogger.log(
                'HANDLER_SEEK_SUPERSEDED',
                fields: {
                  'source': source,
                  'expectedGeneration': expectedGeneration,
                  'currentGeneration': _transitionGeneration,
                },
              );
              return;
            }
            await _player.seek(position);
            unawaited(saveResume());
            _recordPlayerSnapshot(
              'HANDLER_SEEK_COMPLETED',
              extraFields: {
                'source': source,
                'positionMs': position.inMilliseconds,
              },
            );
          });
        } catch (error, stackTrace) {
          failure = error;
          failureStackTrace = stackTrace;
        }
      }
    } finally {
      _seekDrainRunning = false;
      final completers = List<Completer<void>>.from(_seekCompleters);
      _seekCompleters.clear();
      for (final completer in completers) {
        if (failure == null) {
          completer.complete();
        } else {
          completer.completeError(failure, failureStackTrace);
        }
      }
    }
  }

  Future<bool> _setShuffleMode(bool enabled) async {
    if (_queue.length < 2) return _shuffleEnabled;
    if (enabled == _shuffleEnabled) return _shuffleEnabled;

    final currentItem = _currentItem;
    if (enabled) {
      _queueBeforeShuffle = List<MediaItem>.from(_queue);
      final beforeCurrent = _queue.take(_queueIndex).toList();
      final afterCurrent = _queue.skip(_queueIndex + 1).toList()
        ..shuffle(_random);
      _queue = [...beforeCurrent, ?currentItem, ...afterCurrent];
      _queueIndex = beforeCurrent.length;
      _shuffleEnabled = true;
    } else {
      final originalQueue = _queueBeforeShuffle;
      if (originalQueue != null && currentItem != null) {
        final restoredIndex = originalQueue.indexWhere(
          (item) => item.id == currentItem.id,
        );
        if (restoredIndex >= 0) {
          _queue = List<MediaItem>.from(originalQueue);
          _queueIndex = restoredIndex;
        }
      }
      _queueBeforeShuffle = null;
      _shuffleEnabled = false;
    }

    _publishQueue();
    _publishPlaybackState();
    _diagnosticLogger.log(
      'SHUFFLE_STATE_CHANGED',
      fields: {
        'enabled': _shuffleEnabled,
        'queueIndex': _queueIndex,
        'queueLength': _queue.length,
      },
    );
    unawaited(saveResume());
    return _shuffleEnabled;
  }

  Future<void> _setSleepTimer(int minutes) async {
    _sleepTimer?.cancel();
    _sleepTimer = null;

    if (minutes > 0) {
      _sleepTimerActive = true;
      _sleepTimer = Timer(Duration(minutes: minutes), () {
        unawaited(
          _runCommand('sleepTimer', 'HANDLER_SLEEP_TIMER_EXPIRED', () async {
            _diagnosticLogger.log(
              'SLEEP_TIMER_EXPIRED',
              fields: {
                'playing': _player.playing,
                'positionMs': _player.position.inMilliseconds,
                'songId': _currentItem?.id,
              },
            );
            await _pauseCurrent(source: 'sleepTimer');
            _sleepTimerActive = false;
            _publishCustomState();
            _diagnosticLogger.log('FOREGROUND_SERVICE_RETAINED_ON_PAUSE');
          }).catchError((Object error, StackTrace stackTrace) {
            _diagnosticLogger.log(
              'SLEEP_TIMER_ERROR',
              fields: {'errorType': error.runtimeType.toString()},
            );
          }),
        );
      });
      _diagnosticLogger.log('SLEEP_TIMER_SET', fields: {'minutes': minutes});
    } else {
      _sleepTimerActive = false;
      _diagnosticLogger.log('SLEEP_TIMER_CLEARED');
    }
    _publishCustomState();
  }

  void _onPlayerState(PlayerState state) {
    _recordPlayerSnapshot('PLAYER_STATE', state: state);
    _publishPlaybackState(playerState: state);

    if (state.processingState == ProcessingState.completed) {
      _diagnosticLogger.log(
        'COMPLETION_CHECK',
        fields: {
          'handledCurrentCompletion': _handledCurrentCompletion,
          'loadingTrack': _loadingTrack,
          'queueIndex': _queueIndex,
          'queueLength': _queue.length,
        },
      );
      if (!_handledCurrentCompletion && !_loadingTrack) {
        _handledCurrentCompletion = true;
        final expectedGeneration = _transitionGeneration;
        _diagnosticLogger.log(
          'COMPLETION_ADVANCE',
          fields: {'source': 'autoCompletion', 'queueIndex': _queueIndex},
        );
        unawaited(
          _runCommand(
            'autoCompletion',
            'HANDLER_AUTO_ADVANCE_REQUESTED',
            () async {
              if (expectedGeneration != _transitionGeneration || _queue.isEmpty) return;
              if (_repeatMode == AudioServiceRepeatMode.none && _queueIndex == _queue.length - 1) {
                await _pauseCurrent(source: 'autoCompletion');
                return;
              }
              await _skipToIndexWithGeneration(
                _repeatMode == AudioServiceRepeatMode.one ? _queueIndex : _queueIndex + 1,
                source: 'autoCompletion', expectedGeneration: expectedGeneration,
              );
            },
          ).catchError((Object error, StackTrace stackTrace) {
            _diagnosticLogger.log(
              'AUTO_ADVANCE_ERROR',
              fields: {'errorType': error.runtimeType.toString()},
            );
          }),
        );
      }
    }
  }

  void _onPlaybackEvent(PlaybackEvent event) {
    final receivedAt = DateTime.now();
    final receivedElapsed = _diagnosticClock.elapsed;
    final shouldLog =
        _lastPlaybackEventLoggedElapsed == null ||
        receivedElapsed - _lastPlaybackEventLoggedElapsed! >=
            const Duration(seconds: 10) ||
        event.processingState != _lastLoggedPlaybackProcessingState;

    _lastPlaybackEvent = event;
    _lastPlaybackEventReceivedAt = receivedAt;
    _lastPlaybackEventReceivedElapsed = receivedElapsed;

    if (shouldLog) {
      _lastPlaybackEventLoggedElapsed = receivedElapsed;
      _lastLoggedPlaybackProcessingState = event.processingState;
      _recordPlayerSnapshot('PLAYBACK_EVENT_SAMPLE');
    }
    _publishPlaybackState(logSnapshot: false);
  }

  void _recordPeriodicPosition(Timer timer) {
    final elapsed = _diagnosticClock.elapsed;
    final previousElapsed = _lastDiagnosticPositionTickElapsed;
    final interval = previousElapsed == null
        ? elapsed
        : elapsed - previousElapsed;
    _lastDiagnosticPositionTickElapsed = elapsed;
    if (_currentItem == null) return;

    const expectedInterval = Duration(seconds: 30);
    final delay = interval > expectedInterval
        ? interval - expectedInterval
        : Duration.zero;
    _recordPlayerSnapshot(
      'POSITION_30S',
      extraFields: {
        'intervalSincePreviousTickMs': interval.inMilliseconds,
        'delayBeyond30sMs': delay.inMilliseconds,
      },
    );
  }

  void _recordPlayerSnapshot(
    String event, {
    PlayerState? state,
    Map<String, Object?> extraFields = const {},
  }) {
    final position = _player.position;
    final playbackEvent = _lastPlaybackEvent;
    final receivedElapsed = _lastPlaybackEventReceivedElapsed;
    _diagnosticLogger.log(
      event,
      fields: {
        'playing': state?.playing ?? _player.playing,
        'processingState':
            state?.processingState.name ?? _player.processingState.name,
        'positionMs': position.inMilliseconds,
        'durationMs': _player.duration?.inMilliseconds,
        'bufferedPositionMs': _player.bufferedPosition.inMilliseconds,
        'songId': _currentItem?.id,
        'queueIndex': _queueIndex,
        'queueLength': _queue.length,
        'loadingTrack': _loadingTrack,
        'handledCurrentCompletion': _handledCurrentCompletion,
        'sleepTimerActive': _sleepTimerActive,
        'eventPositionMs': playbackEvent?.updatePosition.inMilliseconds,
        'eventUpdateTime': playbackEvent?.updateTime.toIso8601String(),
        'estimatedPositionMs': position.inMilliseconds,
        'estimatedMinusEventPositionMs': playbackEvent == null
            ? null
            : (position - playbackEvent.updatePosition).inMilliseconds,
        'playbackEventLastReceivedAt': _lastPlaybackEventReceivedAt
            ?.toIso8601String(),
        'playbackEventAgeMs': receivedElapsed == null
            ? null
            : (_diagnosticClock.elapsed - receivedElapsed).inMilliseconds,
        'foregroundServiceExpected': _foregroundServiceExpected,
        ...extraFields,
      },
    );
  }

  void _publishPlaybackState({
    PlayerState? playerState,
    AudioProcessingState? processingState,
    int? errorCode,
    String? errorMessage,
    bool logSnapshot = true,
  }) {
    final previous = playbackState.value;
    final currentItem = _currentItem;
    final isPlaying = playerState?.playing ?? _player.playing;
    final mappedState =
        processingState ??
        _mapProcessingState(
          playerState?.processingState ?? _player.processingState,
        );
    final controls = <MediaControl>[
      if (_queue.length > 1) MediaControl.skipToPrevious,
      isPlaying ? MediaControl.pause : MediaControl.play,
      if (_queue.isNotEmpty) MediaControl.skipToNext,
    ];
    final compactIndices = controls.length >= 3
        ? const [0, 1, 2]
        : <int>[if (controls.isNotEmpty) 0];

    playbackState.add(
      PlaybackState(
        controls: controls,
        androidCompactActionIndices: compactIndices,
        systemActions: const {MediaAction.seek},
        processingState: mappedState,
        playing: isPlaying,
        updatePosition: _player.position,
        bufferedPosition: _player.bufferedPosition,
        speed: _player.speed,
        queueIndex: currentItem == null ? null : _queueIndex,
        repeatMode: _repeatMode,
        shuffleMode: _shuffleEnabled
            ? AudioServiceShuffleMode.all
            : AudioServiceShuffleMode.none,
        errorCode: errorCode,
        errorMessage: errorMessage,
      ),
    );
    _publishCustomState();

    if (!previous.playing && isPlaying) {
      _foregroundServiceExpected = true;
      _diagnosticLogger.log(
        'FOREGROUND_SERVICE_START_SIGNAL',
        fields: {
          'source': _foregroundServiceStartSource,
          'trigger': 'playbackStatePlaying',
          'platformStartConfirmed': false,
        },
      );
    } else if (previous.playing && !isPlaying) {
      if (mappedState == AudioProcessingState.idle ||
          androidStopForegroundOnPause) {
        _foregroundServiceExpected = false;
        _diagnosticLogger.log(
          'FOREGROUND_SERVICE_STOP_SIGNAL',
          fields: {
            'source': _lastCommandSource,
            'trigger': mappedState == AudioProcessingState.idle
                ? 'processingStateIdle'
                : 'playbackPaused',
            'platformStopConfirmed': false,
          },
        );
      } else {
        _diagnosticLogger.log(
          'FOREGROUND_SERVICE_RETAINED',
          fields: {
            'source': _lastCommandSource,
            'trigger': mappedState.name,
            'foregroundServiceExpected': _foregroundServiceExpected,
          },
        );
      }
    }
    if (logSnapshot) {
      _recordPlayerSnapshot(
        'HANDLER_PLAYBACK_STATE',
        extraFields: {
          'previousPlaying': previous.playing,
          'currentPlaying': isPlaying,
          'audioProcessingState': mappedState.name,
        },
      );
    }
  }

  void _publishCustomState() {
    customState.add({
      'loadingTrack': _loadingTrack,
      'sleepTimerActive': _sleepTimerActive,
      'shuffleEnabled': _shuffleEnabled,
      'foregroundServiceExpected': _foregroundServiceExpected,
    });
  }

  AudioProcessingState _mapProcessingState(ProcessingState state) {
    switch (state) {
      case ProcessingState.idle:
        return AudioProcessingState.idle;
      case ProcessingState.loading:
        return AudioProcessingState.loading;
      case ProcessingState.buffering:
        return AudioProcessingState.buffering;
      case ProcessingState.ready:
        return AudioProcessingState.ready;
      case ProcessingState.completed:
        return AudioProcessingState.completed;
    }
  }

  Future<void> _observeAudioSession() async {
    try {
      final session = await AudioSession.instance;
      _diagnosticLogger.log(
        'AUDIO_SESSION_OBSERVATION_STARTED',
        fields: {'configured': session.isConfigured},
      );
      _subscriptions.add(
        session.interruptionEventStream.listen(
          (event) {
            _diagnosticLogger.log(
              'AUDIO_INTERRUPTION',
              fields: {
                'begin': event.begin,
                'type': event.type.name,
                'playing': _player.playing,
                'processingState': _player.processingState.name,
                'positionMs': _player.position.inMilliseconds,
                'songId': _currentItem?.id,
              },
            );
          },
          onError: (Object error) {
            _diagnosticLogger.log(
              'AUDIO_INTERRUPTION_STREAM_FAILURE',
              fields: {'errorType': error.runtimeType.toString()},
            );
          },
        ),
      );
      _subscriptions.add(
        session.becomingNoisyEventStream.listen(
          (_) => _diagnosticLogger.log(
            'AUDIO_BECOMING_NOISY',
            fields: {
              'playing': _player.playing,
              'positionMs': _player.position.inMilliseconds,
            },
          ),
          onError: (Object error) {
            _diagnosticLogger.log(
              'AUDIO_NOISY_STREAM_FAILURE',
              fields: {'errorType': error.runtimeType.toString()},
            );
          },
        ),
      );
      _subscriptions.add(
        session.devicesChangedEventStream.listen(
          (event) {
            _diagnosticLogger.log(
              'AUDIO_DEVICES_CHANGED',
              fields: {
                'addedTypes': event.devicesAdded
                    .map((device) => device.type.name)
                    .toList(),
                'removedTypes': event.devicesRemoved
                    .map((device) => device.type.name)
                    .toList(),
              },
            );
          },
          onError: (Object error) {
            _diagnosticLogger.log(
              'AUDIO_DEVICE_EVENT_FAILURE',
              fields: {'errorType': error.runtimeType.toString()},
            );
          },
        ),
      );
      _subscriptions.add(
        session.devicesStream.listen(
          (devices) {
            _diagnosticLogger.log(
              'AUDIO_DEVICES_SNAPSHOT',
              fields: {
                'types': devices.map((device) => device.type.name).toList(),
              },
            );
          },
          onError: (Object error) {
            _diagnosticLogger.log(
              'AUDIO_DEVICE_SNAPSHOT_FAILURE',
              fields: {'errorType': error.runtimeType.toString()},
            );
          },
        ),
      );
    } catch (error) {
      _diagnosticLogger.log(
        'AUDIO_SESSION_OBSERVATION_FAILURE',
        fields: {
          'errorType': error.runtimeType.toString(),
          'message': '$error',
        },
      );
    }
  }

  @override
  Future<void> setRepeatMode(AudioServiceRepeatMode repeatMode) =>
      _runCommand('repeatControl', 'HANDLER_REPEAT_MODE_REQUESTED', () async {
        _repeatMode = repeatMode == AudioServiceRepeatMode.one
            ? AudioServiceRepeatMode.one
            : repeatMode == AudioServiceRepeatMode.none
                ? AudioServiceRepeatMode.none : AudioServiceRepeatMode.all;
        _publishPlaybackState();
        unawaited(saveResume());
      });

  String? _stringValue(Object? value) {
    if (value is String) return value;
    if (value is int) return value.toString();
    return null;
  }

  Map<String, Object?>? _mapValue(Object? value) {
    if (value is! Map) return null;
    return value.map(
      (key, value) => MapEntry(key.toString(), value as Object?),
    );
  }
}
