String normalizeLibrarySearch(String value) {
  return String.fromCharCodes(value.runes.map((c) {
    if (c == 0x3000) return 32;
    if (c >= 0xff01 && c <= 0xff5e) return c - 0xfee0;
    // Half-width katakana, including voiced marks.
    const kana = '。「」、・ヲァィゥェォャュョッーアイウエオカキクケコサシスセソタチツテトナニヌネノハヒフヘホマミムメモヤユヨラリルレロワン';
    if (c >= 0xff61 && c <= 0xff9d) return kana.codeUnitAt(c - 0xff61);
    if (c == 0xff9e || c == 0x3099) return 0x3099;
    if (c == 0xff9f || c == 0x309a) return 0x309a;
    return c;
  })).replaceAllMapped(RegExp(r'([カキクケコサシスセソタチツテトハヒフヘホウ])\u3099'), (m) {
    final i = 'カキクケコサシスセソタチツテトハヒフヘホウ'.indexOf(m[1]!);
    return 'ガギグゲゴザジズゼゾダヂヅデドバビブベボヴ'[i];
  }).replaceAllMapped(RegExp(r'([ハヒフヘホ])\u309a'), (m) =>
    'パピプペポ'['ハヒフヘホ'.indexOf(m[1]!)])
    .toLowerCase().trim();
}

class LibrarySearchQuery {
  LibrarySearchQuery(String input)
    : _terms = normalizeLibrarySearch(input)
          .split(RegExp(r'\s+'))
          .where((term) => term.isNotEmpty)
          .toList();

  final List<String> _terms;

  bool get isEmpty => _terms.isEmpty;

  bool matchesSong(String title, String? artist) =>
      _matches('$title ${artist ?? ''}');

  bool matchesAlbum(String album, String? artist) =>
      _matches('$album ${artist ?? ''}');

  bool matchesArtist(String artist) => _matches(artist);

  bool _matches(String value) {
    if (isEmpty) return false;
    final normalized = normalizeLibrarySearch(value);
    return _terms.every(normalized.contains);
  }
}
