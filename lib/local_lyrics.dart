import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

class LyricLine {
  const LyricLine(this.time, this.text);
  final Duration time;
  final String text;
}

class LocalLyrics {
  const LocalLyrics(this.text, this.lines);
  final String text;
  final List<LyricLine> lines;

  static LocalLyrics parse(String source) {
    final lines = <LyricLine>[];
    final stamp = RegExp(r'\[(\d+):(\d{2})(?:[.:](\d{1,3}))?\]');
    final inline = RegExp(r'<(\d+):(\d{2})(?:[.:](\d{1,3}))?>');
    final metadata = RegExp(r'^\s*\[(?:ar|al|ti|by|offset|length|re|ve|au|la):[^\]]*\]\s*$', caseSensitive: false);
    final offset = int.tryParse(RegExp(r'\[offset:([+-]?\d+)\]', caseSensitive: false).firstMatch(source)?.group(1) ?? '') ?? 0;
    final plain = <String>[];
    Duration time(Match m) {
      final fraction = (m.group(3) ?? '').padRight(3, '0');
      final ms = int.parse(m.group(1)!) * 60000 +
          int.parse(m.group(2)!) * 1000 + int.parse(fraction) + offset;
      return Duration(milliseconds: ms < 0 ? 0 : ms);
    }
    for (final row in const LineSplitter().convert(source)) {
      if (metadata.hasMatch(row)) continue;
      final matches = stamp.allMatches(row).toList();
      final words = inline.allMatches(row).toList();
      final text = row.replaceAll(stamp, '').replaceAll(inline, '').trim();
      plain.add(text);
      if (text.isEmpty) continue;
      if (matches.isNotEmpty) {
        for (final m in matches) {
          lines.add(LyricLine(time(m), text));
        }
      } else if (words.isNotEmpty) {
        lines.add(LyricLine(time(words.first), text));
      }
    }
    lines.sort((a, b) => a.time.compareTo(b.time));
    return LocalLyrics(plain.join('\n').trim(), List.unmodifiable(lines));
  }

  int activeIndex(Duration position) {
    var low = 0;
    var high = lines.length;
    while (low < high) {
      final mid = (low + high) ~/ 2;
      if (lines[mid].time <= position) {
        low = mid + 1;
      } else {
        high = mid;
      }
    }
    return low - 1;
  }
}

class LocalLyricsLoader {
  static const maxBytes = 1024 * 1024;

  static Future<LocalLyrics?> load(String path, {void Function(Map<String, Object?>)? onDiagnostic}) async {
    LocalLyrics? report(String source, String? raw) {
      final result = raw == null ? null : LocalLyrics.parse(raw);
      onDiagnostic?.call({
        'source': source,
        'found': result != null && result.text.isNotEmpty,
        'syncedLines': result?.lines.length ?? 0,
        'squareTags': raw == null ? 0 : RegExp(r'\[\d+:\d{2}(?:[.:]\d{1,3})?\]').allMatches(raw).length,
        'inlineTags': raw == null ? 0 : RegExp(r'<\d+:\d{2}(?:[.:]\d{1,3})?>').allMatches(raw).length,
      });
      return result;
    }
    LocalLyrics? fallback;
    final dot = path.lastIndexOf('.');
    if (dot > path.lastIndexOf('/')) {
      for (final extension in ['.lrc', '.LRC']) {
        try {
          final file = File(path.substring(0, dot) + extension);
          final input = await file.open();
          try {
            if (await input.length() > maxBytes) continue;
            final bytes = await input.read(maxBytes + 1);
            if (bytes.length > maxBytes) continue;
            final value = report('sidecar_lrc', utf8.decode(bytes));
            if (value != null && value.text.isNotEmpty) {
              if (value.lines.isNotEmpty) return value;
              fallback ??= value;
            }
          } finally {
            await input.close();
          }
        } catch (_) {}
      }
    }
    RandomAccessFile? file;
    try {
      file = await File(path).open();
      final header = await file.read(4);
      final magic = latin1.decode(header);
      if (magic != 'fLaC') {
        String? value;
        if (magic == 'OggS') {
          value = await _oggLyrics(file);
        } else if (magic.startsWith('ID3')) {
          value = await _id3Lyrics(file);
        } else {
          value = await _mp4Lyrics(file);
        }
        final embedded = report(magic == 'OggS' ? 'ogg_comment' : magic.startsWith('ID3') ? 'id3' : 'mp4', value);
        return embedded != null && embedded.lines.isNotEmpty ? embedded : fallback ?? embedded;
      }
      var budget = maxBytes;
      while (budget >= 4) {
        final h = await file.read(4);
        if (h.length != 4) break;
        final size = (h[1] << 16) | (h[2] << 8) | h[3];
        budget -= 4;
        if ((h[0] & 127) == 4) {
          if (size > budget) break;
          final bytes = await file.read(size);
          final value = _vorbisLyrics(bytes);
          if (value != null && value.trim().isNotEmpty) {
            final embedded = report('flac_comment', value);
            if (embedded != null && embedded.lines.isNotEmpty) return embedded;
            fallback ??= embedded;
          }
        } else {
          await file.setPosition(await file.position() + size);
        }
        if ((h[0] & 128) != 0) break;
      }
    } catch (_) {
      return fallback;
    } finally {
      await file?.close();
    }
    return fallback;
  }


  static int _be(Uint8List b, int p, int n) {
    var v = 0;
    for (var i = 0; i < n; i++) { v = (v << 8) | b[p+i]; }
    return v;
  }

  static int _sync(Uint8List b, int p) {
    var v = 0;
    for (var i = 0; i < 4; i++) {
      if (b[p+i] > 127) throw const FormatException();
      v = (v << 7) | b[p+i];
    }
    return v;
  }

  static String _decode(Uint8List b, int encoding) {
    if (encoding == 0) return latin1.decode(b);
    if (encoding == 3) return utf8.decode(b, allowMalformed: true);
    var little = false;
    var p = 0;
    if (b.length >= 2 && b[0] == 255 && b[1] == 254) {
      little = true; p = 2;
    } else if (b.length >= 2 && b[0] == 254 && b[1] == 255) {
      p = 2;
    }
    final units = <int>[];
    for (; p+1 < b.length; p+=2) {
      units.add(little ? b[p] | (b[p+1]<<8) : (b[p]<<8) | b[p+1]);
    }
    return String.fromCharCodes(units);
  }

  static Future<String?> _mp4Lyrics(RandomAccessFile f) async {
    final length = await f.length();
    var boxes = 0;
    var budget = maxBytes;
    Future<String?> walk(int start, int end, int depth, bool lyric) async {
      if (depth > 8) return null;
      var p = start;
      while (p+8 <= end && boxes++ < 20000 && budget >= 8) {
        await f.setPosition(p);
        final h = await f.read(8);
        if (h.length != 8) break;
        budget -= 8;
        var size = _be(h,0,4);
        final type = latin1.decode(h.sublist(4));
        var head = 8;
        if (size == 1) {
          final ext = await f.read(8);
          if (ext.length != 8) break;
          budget -= 8;
          size = _be(ext,0,8); head = 16;
        } else if (size == 0) { size = end-p; }
        if (size < head || size > end-p) break;
        final body = p+head;
        if (lyric && type == 'data' && size-head >= 8 && size-head <= budget) {
          final data = await f.read(size-head);
          budget -= data.length;
          if (data.length >= 8) {
            final kind = _be(data,0,4) & 0xffffff;
            final value = _decode(Uint8List.sublistView(data,8), kind == 2 ? 2 : 3).replaceAll('\u0000','').trim();
            if (value.isNotEmpty) return value;
          }
        } else if (['moov','udta','meta','ilst','©lyr'].contains(type)) {
          final child = await walk(body+(type=='meta'?4:0),p+size,depth+1,type=='©lyr');
          if (child != null) return child;
        }
        p += size;
      }
      return null;
    }
    return walk(0,length,0,false);
  }

  static Future<String?> _id3Lyrics(RandomAccessFile f) async {
    await f.setPosition(0);
    final h = await f.read(10);
    if (h.length != 10 || h[3] < 2 || h[3] > 4) return null;
    final version = h[3];
    final size = _sync(h,6);
    if (size > 4*maxBytes || (h[5]&128)!=0) return null;
    final b = await f.read(size);
    var p = 0;
    if ((h[5]&64)!=0) {
      if (version == 2 || b.length < 4) return null;
      p = version == 4 ? _sync(b,0) : 4+_be(b,0,4);
    }
    String? plain;
    while (p+(version==2?6:10)<=b.length) {
      final header = version==2?6:10;
      final id = latin1.decode(b.sublist(p,p+(version==2?3:4)));
      final n = version==2?_be(b,p+3,3):version==4?_sync(b,p+4):_be(b,p+4,4);
      if (n<=0 || n>b.length-p-header) break;
      final flags = version==2?0:b[p+9];
      final start = p+header;
      p = start+n;
      if (flags!=0 || n<5 || n>maxBytes || !['USLT','ULT','SYLT','SLT'].contains(id)) continue;
      final enc = b[start];
      if (enc>3) continue;
      final sync = id=='SYLT'||id=='SLT';
      var q = start+(sync?6:4);
      if (q>=p) continue;
      final wide = enc==1||enc==2;
      int terminator(int from) {
        for(var i=from;i<p;i+=wide?2:1) {
          if(b[i]==0 && (!wide || (i+1<p && b[i+1]==0))) return i;
        }
        return p;
      }
      final descEnd = terminator(q);
      q = descEnd+(wide?2:1);
      if(q>p) continue;
      if (!sync) {
        plain ??= _decode(Uint8List.sublistView(b,q,p),enc).replaceAll('\u0000','').trim();
      } else if (b[start+4]==2) {
        final rows = <String>[];
        while(q<p) {
          final e=terminator(q);
          final t=e+(wide?2:1);
          if(t+4>p) break;
          final ms=_be(b,t,4);
          final value=_decode(Uint8List.sublistView(b,q,e),enc);
          final min=(ms~/60000).toString().padLeft(2,'0');
          final sec=(ms~/1000%60).toString().padLeft(2,'0');
          final frac=(ms%1000).toString().padLeft(3,'0');
          rows.add('[$min:$sec.$frac]$value');
          q=t+4;
        }
        if(rows.isNotEmpty) return rows.join('\n');
      }
    }
    return plain;
  }

  static Future<String?> _oggLyrics(RandomAccessFile f) async {
    await f.setPosition(0);
    final packet = BytesBuilder(copy:false);
    var budget = 4*maxBytes;
    int? serial;
    for(var page=0;page<512 && budget>=27;page++) {
      final h=await f.read(27);
      if(h.length!=27 || latin1.decode(h.sublist(0,4))!='OggS') break;
      final id=ByteData.sublistView(h).getUint32(14,Endian.little);
      serial ??= id;
      final segments=await f.read(h[26]);
      if(segments.length!=h[26]) break;
      budget-=27+segments.length;
      for(final n in segments) {
        if(n>budget) return null;
        final chunk=await f.read(n);
        if(chunk.length!=n) return null;
        budget-=n;
        if(id!=serial) continue;
        if(packet.length+n>maxBytes) return null;
        packet.add(chunk);
        if(n<255) {
          final b=packet.takeBytes();
          if(b.length>=8 && latin1.decode(b.sublist(0,8))=='OpusTags') {
            return _vorbisLyrics(Uint8List.sublistView(b,8));
          }
          if(b.length>=7 && b[0]==3 && latin1.decode(b.sublist(1,7))=='vorbis') {
            return _vorbisLyrics(Uint8List.sublistView(b,7));
          }
        }
      }
    }
    return null;
  }

  static String? _vorbisLyrics(Uint8List bytes) {
    final data = ByteData.sublistView(bytes);
    var p = 0;
    int readLength() {
      if (p + 4 > bytes.length) throw const FormatException();
      final n = data.getUint32(p, Endian.little);
      p += 4;
      return n;
    }
    final vendor = readLength();
    p += vendor;
    final count = readLength();
    String? plain;
    for (var i = 0; i < count && i < 10000; i++) {
      final n = readLength();
      if (n > bytes.length - p) break;
      final entry = utf8.decode(bytes.sublist(p, p + n), allowMalformed: true);
      p += n;
      final eq = entry.indexOf('=');
      if (eq < 0) continue;
      final key = entry.substring(0, eq).toUpperCase();
      final value = entry.substring(eq + 1);
      if (['SYNCEDLYRICS', 'SYNCED LYRICS', 'LYRICS', 'UNSYNCEDLYRICS', 'UNSYNCED LYRICS'].contains(key) && value.trim().isNotEmpty) {
        if (LocalLyrics.parse(value).lines.isNotEmpty) return value;
        plain ??= value;
      }
    }
    return plain;
  }
}
