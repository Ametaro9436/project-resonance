import 'package:on_audio_query_pluse/on_audio_query.dart';
import 'tonexa_track.dart';

/// Converts Android MediaStore metadata without changing existing playback IDs.
class LocalTrackAdapter {
  const LocalTrackAdapter();
  static const sourceId = 'android-local';

  TonexaTrack fromSong(SongModel song) {
    final durationMs = song.duration;
    return TonexaTrack(
      identity: TrackIdentity(sourceId: sourceId, itemId: song.id.toString()),
      title: song.title,
      artist: song.artist,
      album: song.album,
      duration: durationMs != null && durationMs > 0
          ? Duration(milliseconds: durationMs)
          : null,
      trackNumber: song.track,
      albumId: song.albumId?.toString(),
      artistId: song.artistId?.toString(),
    );
  }
}
