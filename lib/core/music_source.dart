import 'tonexa_track.dart';

/// Experimental in-process source contract, not a stable plugin ABI.
/// Source IDs identify configured instances, not provider types.
abstract interface class MusicSource {
  String get sourceId;

  /// Enumerate available tracks. Implementations may throw on access failure.
  Future<List<TonexaTrack>> loadTracks();

  /// Resolve a fresh playable location for an identity owned by this source.
  /// Callers must not persist or log the result: it may contain credentials.
  Future<PlaybackLocation> resolvePlayback(TrackIdentity identity);
}

class PlaybackLocation {
  PlaybackLocation({required this.uri, Map<String, String> headers = const {}})
      : headers = Map.unmodifiable(headers);

  final Uri uri;
  final Map<String, String> headers;
}
