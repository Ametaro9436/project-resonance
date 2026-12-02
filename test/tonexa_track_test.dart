import 'package:flutter_test/flutter_test.dart';
import 'package:my_music_player/core/tonexa_track.dart';
import 'package:my_music_player/core/local_track_adapter.dart';
import 'package:on_audio_query_pluse/on_audio_query.dart';

void main() {
  test('identities are scoped by source instance', () {
    const a = TrackIdentity(sourceId: 'local', itemId: '42');
    const b = TrackIdentity(sourceId: 'cloud-account-1', itemId: '42');
    const c = TrackIdentity(sourceId: 'local', itemId: '42');
    expect(a, isNot(b));
    expect(a, c);
    expect({a, b, c}.length, 2);
  });

  test('metadata can exist without a playback URL or duration', () {
    const track = TonexaTrack(
      identity: TrackIdentity(sourceId: 'cloud-account-1', itemId: '42'),
      title: 'Example',
    );
    expect(track.duration, isNull);
    expect(track.artist, isNull);
  });

  test('local adapter preserves Android metadata and identity', () {
    final song = SongModel(<String, dynamic>{
      '_id': 42, 'title': 'Example', 'artist': 'Artist',
      'album': 'Album', 'duration': 120000, 'track': 3,
      'album_id': 7, 'artist_id': 8, '_data': '/sdcard/Music/example.flac',
    });
    final track = const LocalTrackAdapter().fromSong(song);
    expect(track.identity, const TrackIdentity(sourceId: 'android-local', itemId: '42'));
    expect(track.title, 'Example');
    expect(track.duration, const Duration(minutes: 2));
    expect(track.albumId, '7');
    expect(track.artistId, '8');
    expect(track.trackNumber, 3);
  });
}
