import 'package:flutter_test/flutter_test.dart';
import 'package:my_music_player/local_music_library.dart';
import 'package:my_music_player/core/music_source.dart';
import 'package:my_music_player/core/local_music_source.dart';
import 'package:my_music_player/core/tonexa_track.dart';
import 'package:on_audio_query_pluse/on_audio_query.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('one scan populates legacy snapshot and Core metadata', () async {
    final library = _FakeLibrary();
    final source = LocalMusicSource(OnAudioQuery(), library: library);
    final snapshot = await source.loadLibrarySnapshot();
    expect(library.calls, 1);
    expect(snapshot.songs.single.id, 42);
    expect(source.tracks.single.identity.itemId, '42');
    expect(source.tracks.single.title, snapshot.songs.single.title);
    expect(() => source.tracks.clear(), throwsUnsupportedError);
    await source.loadTracks();
    expect(library.calls, 2);
  });

  test('playback location copies headers and keeps them immutable', () {
    final headers = {'Example': 'value'};
    final location = PlaybackLocation(
      uri: Uri.parse('https://example.invalid/audio'),
      headers: headers,
    );
    headers.clear();
    expect(location.headers['Example'], 'value');
    expect(() => location.headers.clear(), throwsUnsupportedError);
  });

  test('local source rejects foreign and unknown identities', () async {
    final MusicSource source = LocalMusicSource(OnAudioQuery());
    expect(source.sourceId, 'android-local');
    await expectLater(
      source.resolvePlayback(const TrackIdentity(sourceId: 'other', itemId: '1')),
      throwsArgumentError,
    );
    await expectLater(
      source.resolvePlayback(const TrackIdentity(sourceId: 'android-local', itemId: '1')),
      throwsStateError,
    );
  });
}

class _FakeLibrary extends LocalMusicLibrary {
  int calls = 0;

  @override
  Future<LocalLibrarySnapshot> load(OnAudioQuery audioQuery) async {
    calls++;
    return LocalLibrarySnapshot([
      SongModel(<String, dynamic>{
        '_id': 42, 'title': 'Example', '_data': '/sdcard/Music/example.flac',
        'duration': 120000,
      }),
    ], [], []);
  }
}
