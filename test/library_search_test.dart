import 'package:flutter_test/flutter_test.dart';
import 'package:my_music_player/library_search.dart';

void main() {
  test('normalizes width, case and whitespace', () {
    expect(normalizeLibrarySearch('　ＡＢＣ　'), 'abc');
  });
  test('normalizes half-width voiced katakana', () {
    expect(normalizeLibrarySearch('ｶﾞﾊﾟ'), 'ガパ');
  });
  test('album names match albums without leaking into song results', () {
    final query = LibrarySearchQuery('Northern Lights');
    expect(query.matchesSong('Other Song', 'Artist'), isFalse);
    expect(query.matchesAlbum('Northern Lights', 'Artist'), isTrue);
    expect(query.matchesSong('Northern Lights', null), isTrue);
    expect(query.matchesAlbum('Other Album', 'Artist'), isFalse);
  });

  test('preserves normalized all-term matching across title and artist', () {
    final query = LibrarySearchQuery('ｶﾞﾊﾟ　ＡＢＣ');
    expect(query.matchesSong('ガパ live', 'ABC'), isTrue);
    expect(query.matchesAlbum('ガパ live', 'ABC'), isTrue);
    expect(query.matchesSong('ガパ live', null), isFalse);
    expect(query.matchesArtist('ABC ガパ'), isTrue);
    expect(query.matchesArtist('ABC'), isFalse);
  });

  test('blank queries do not return matches in any category', () {
    final query = LibrarySearchQuery('　 ');
    expect(query.isEmpty, isTrue);
    expect(query.matchesSong('Title', 'Artist'), isFalse);
    expect(query.matchesAlbum('Album', 'Artist'), isFalse);
    expect(query.matchesArtist('Artist'), isFalse);
  });
}
