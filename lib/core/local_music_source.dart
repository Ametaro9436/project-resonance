import 'dart:io';

import 'package:on_audio_query_pluse/on_audio_query.dart';
import '../local_music_library.dart';
import 'local_track_adapter.dart';
import 'music_source.dart';
import 'tonexa_track.dart';

/// Experimental adapter around the existing Music-folder library.
class LocalMusicSource implements MusicSource {
  LocalMusicSource(this._query, {LocalMusicLibrary library = const LocalMusicLibrary()})
      : _library = library;

  final OnAudioQuery _query;
  final LocalMusicLibrary _library;
  final _adapter = const LocalTrackAdapter();
  Map<TrackIdentity, String> _paths = {};
  int _generation = 0;
  List<TonexaTrack> _tracks = const [];

  List<TonexaTrack> get tracks => _tracks;

  @override
  String get sourceId => LocalTrackAdapter.sourceId;

  @override
  Future<List<TonexaTrack>> loadTracks() async {
    await loadLibrarySnapshot();
    return _tracks;
  }

  /// Transitional bridge: one scan supplies both legacy UI and Core metadata.
  Future<LocalLibrarySnapshot> loadLibrarySnapshot() async {
    final generation = ++_generation;
    _paths = {};
    _tracks = const [];
    final snapshot = await _library.load(_query);
    final paths = <TrackIdentity, String>{};
    final tracks = <TonexaTrack>[];
    for (final song in snapshot.songs) {
      final track = _adapter.fromSong(song);
      paths[track.identity] = song.data;
      tracks.add(track);
    }
    if (generation != _generation) {
      throw StateError('Library load superseded');
    }
    _paths = paths;
    _tracks = List.unmodifiable(tracks);
    return snapshot;
  }

  @override
  Future<PlaybackLocation> resolvePlayback(TrackIdentity identity) async {
    if (identity.sourceId != sourceId) {
      throw ArgumentError('Track belongs to another source');
    }
    final path = _paths[identity];
    final generation = _generation;
    if (path == null || !_library.isInMusicFolder(path)) {
      throw StateError('Track is not in the current local library');
    }
    if (!await File(path).exists() || generation != _generation) {
      throw StateError('Local track is unavailable');
    }
    return PlaybackLocation(uri: Uri.file(path));
  }
}
