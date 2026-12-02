import 'package:on_audio_query_pluse/on_audio_query.dart';

class LocalLibrarySnapshot {
  const LocalLibrarySnapshot(this.songs, this.albums, this.artists);
  final List<SongModel> songs;
  final List<AlbumModel> albums;
  final List<ArtistModel> artists;
}

class LocalMusicLibrary {
  const LocalMusicLibrary();
  bool isInMusicFolder(String filePath) {
    final path = filePath.replaceAll('\\', '/').toLowerCase();
    const musicRoots = <String>[
      '/storage/emulated/0/music/',
      '/storage/self/primary/music/',
      '/sdcard/music/',
    ];
    if (path.split('/').any((part) => part == '.' || part == '..')) return false;
    return musicRoots.any((root) => path.startsWith(root));
  }


  Future<LocalLibrarySnapshot> load(OnAudioQuery audioQuery) async {
    final permitted =
        await audioQuery.checkAndRequest(retryRequest: true);

    if (!permitted) {
      throw Exception('音楽ライブラリへのアクセスが許可されていません。');
    }

    final allSongs = await audioQuery.querySongs();
    final songs = allSongs
        .where((song) => isInMusicFolder(song.data))
        .toList();

    final allAlbums = await audioQuery.queryAlbums();
    final allArtists = await audioQuery.queryArtists();

    final albumIds = songs
        .map((song) => song.albumId)
        .whereType<int>()
        .toSet();
    final artistIds = songs
        .map((song) => song.artistId)
        .whereType<int>()
        .toSet();
    final albumNames = songs
        .map((song) => song.album)
        .whereType<String>()
        .toSet();
    final artistNames = songs
        .map((song) => song.artist)
        .whereType<String>()
        .toSet();

    final albums = allAlbums.where((album) {
      if (albumIds.isNotEmpty) return albumIds.contains(album.id);
      return albumNames.contains(album.album);
    }).toList();

    final artists = allArtists.where((artist) {
      if (artistIds.isNotEmpty) return artistIds.contains(artist.id);
      return artistNames.contains(artist.artist);
    }).toList();

    songs.sort((a, b) {
      if (a.albumId == b.albumId) {
        final aTrack = a.track ?? 0;
        final bTrack = b.track ?? 0;

        if (aTrack > 0 && bTrack > 0 && aTrack != bTrack) {
          return aTrack.compareTo(bTrack);
        }
      }

      return a.title.toLowerCase().compareTo(
            b.title.toLowerCase(),
          );
    });

    albums.sort(
      (a, b) => a.album.toLowerCase().compareTo(
            b.album.toLowerCase(),
          ),
    );

    artists.sort(
      (a, b) => a.artist.toLowerCase().compareTo(
            b.artist.toLowerCase(),
          ),
    );

    return LocalLibrarySnapshot(songs, albums, artists);
  }

  List<SongModel> songsForAlbum(List<SongModel> songs, AlbumModel album) {
    final result = songs.where((song) {
      if (song.albumId != null) {
        return song.albumId == album.id;
      }

      return song.album == album.album &&
          song.artist == album.artist;
    }).toList();

    result.sort((a, b) {
      final aTrack = a.track ?? 0;
      final bTrack = b.track ?? 0;

      if (aTrack > 0 && bTrack > 0 && aTrack != bTrack) {
        return aTrack.compareTo(bTrack);
      }

      if (aTrack > 0 && bTrack <= 0) return -1;
      if (bTrack > 0 && aTrack <= 0) return 1;

      return a.title.toLowerCase().compareTo(
            b.title.toLowerCase(),
          );
    });

    return result;
  }

  List<AlbumModel> albumsForArtist(List<AlbumModel> albums, ArtistModel artist) {
    return albums.where((album) {
      if (album.artistId != null) {
        return album.artistId == artist.id;
      }

      return album.artist == artist.artist;
    }).toList();
  }


}
