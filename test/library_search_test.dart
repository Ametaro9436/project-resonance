import 'package:flutter_test/flutter_test.dart';
import 'package:my_music_player/library_search.dart';

void main() {
  test('normalizes width, case and whitespace', () {
    expect(normalizeLibrarySearch('　ＡＢＣ　'), 'abc');
  });
  test('normalizes half-width voiced katakana', () {
    expect(normalizeLibrarySearch('ｶﾞﾊﾟ'), 'ガパ');
  });
}
