import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:my_music_player/audio_info_analyzer.dart';

void main() {
  test('detects WAV PCM from content even with an MP3 extension', () async {
    final result = await _analyze(
      'wrong_extension.mp3',
      _waveFile(
        format: _waveFormat(sampleRate: 96000, channels: 2, bitsPerSample: 24),
      ),
      'mp3',
    );

    expect(result.status, AudioInfoStatus.success);
    expect(result.codec, 'PCM');
    expect(result.container, 'WAV');
    expect(result.sampleRate, 96000);
    expect(result.bitsPerSample, 24);
    expect(result.bitrateKbps, 4608);
    expect(result.bitrateKind, AudioInfoBitrateKind.streamAverage);
  });

  test(
    'reports WAVE extensible valid and stored bit depths separately',
    () async {
      final format = _waveExtensibleFormat(
        sampleRate: 48000,
        channels: 2,
        validBits: 24,
        storedBits: 32,
        subFormat: 1,
      );
      final result = await _analyze(
        'valid.wav',
        _waveFile(format: format),
        'wav',
      );

      expect(result.codec, 'PCM');
      expect(result.bitsPerSample, 24);
      expect(result.storedBitsPerSample, 32);
      expect(result.bitrateKbps, 3072);
      expect(result.displayText, contains('24 bit (32 stored)'));
    },
  );

  test('parses IEEE Float WAVE without converting output depth', () async {
    final result = await _analyze(
      'float.wav',
      _waveFile(
        format: _waveFormat(
          formatTag: 3,
          sampleRate: 96000,
          channels: 2,
          bitsPerSample: 32,
        ),
      ),
      'wav',
    );

    expect(result.codec, 'IEEE Float');
    expect(result.bitsPerSample, 32);
    expect(result.bitrateKbps, 6144);
  });

  test('labels FLAC whole-file bitrate as an estimate', () async {
    final result = await _analyze(
      'estimated.flac',
      _flacStreamInfo(totalSamples: 960000, trailingBytes: 10000),
      'flac',
    );

    expect(result.codec, 'FLAC');
    expect(result.bitrateKind, AudioInfoBitrateKind.fileEstimate);
    expect(result.bitrateKbps, closeTo(8.03, 0.01));
    expect(result.displayText, 'FLAC ・ 24 bit / 96 kHz / ~8 kbps');
  });

  test('shows a partial bitrate average without its method suffix', () {
    const result = AudioInfoResult(
      status: AudioInfoStatus.success,
      extension: 'aac',
      codec: 'AAC',
      sampleRate: 44100,
      bitrateKbps: 230,
      bitrateKind: AudioInfoBitrateKind.sampledAverage,
    );

    expect(result.displayText, 'AAC ・ 44.1 kHz / ~230 kbps');
  });

  test(
    'parses AIFF PCM sample rate, bit depth, and exact PCM bitrate',
    () async {
      final result = await _analyze('sample.aiff', _aiffFile(), 'aiff');

      expect(result.status, AudioInfoStatus.success);
      expect(result.codec, 'PCM');
      expect(result.container, 'AIFF');
      expect(result.sampleRate, 44100);
      expect(result.bitsPerSample, 16);
      expect(result.bitrateKbps, 1411.2);
    },
  );

  test('parses AIFC PCM little-endian from the compression code', () async {
    final result = await _analyze('sample.aifc', _aifcFile(), 'aifc');

    expect(result.status, AudioInfoStatus.success);
    expect(result.codec, 'PCM little-endian');
    expect(result.container, 'AIFC');
    expect(result.sampleRate, 44100);
    expect(result.bitsPerSample, 24);
  });

  test('uses the coded sample width for AIFC mu-law', () async {
    final result = await _analyze(
      'sample.aifc',
      _aifcFile(compression: 'ulaw'),
      'aifc',
    );

    expect(result.codec, 'mu-law');
    expect(result.bitsPerSample, 8);
    expect(result.bitrateKbps, 705.6);
  });

  test('calculates MP3 average bitrate from scanned CBR frames', () async {
    final frame = _mp3Frame();
    final result = await _analyze(
      'track.mp3',
      _join([frame, frame, frame]),
      'mp3',
    );

    expect(result.codec, 'MP3 (MPEG-1 Layer III)');
    expect(result.sampleRate, 44100);
    expect(result.bitsPerSample, isNull);
    expect(result.bitrateKbps, closeTo(127.7, 0.1));
    expect(result.bitrateKind, AudioInfoBitrateKind.streamAverage);
  });

  test('uses the ID3v2.4 size when skipping a tag with a footer', () async {
    final frame = _mp3Frame();
    final footer = [...'3DI'.codeUnits, 4, 0, 0x10, ..._synchsafe(10)];
    final bytes = _join([
      'ID3'.codeUnits,
      [4, 0, 0x10],
      _synchsafe(10),
      footer,
      frame,
    ]);

    final result = await _analyze('footer.mp3', bytes, 'mp3');

    expect(result.codec, 'MP3 (MPEG-1 Layer III)');
    expect(result.bitrateKbps, closeTo(128, 1));
  });

  test('uses Xing frame and byte counts for MP3 VBR average bitrate', () async {
    final firstFrame = _mp3Frame();
    firstFrame.setRange(36, 40, 'Xing'.codeUnits);
    firstFrame.setRange(40, 44, _u32be(3));
    firstFrame.setRange(44, 48, _u32be(100));
    firstFrame.setRange(48, 52, _u32be(firstFrame.length * 100));
    final otherFrame = _mp3Frame();
    final file = _join([firstFrame, ...List.filled(99, otherFrame)]);

    final result = await _analyze('vbr.mp3', file, 'mp3');

    expect(result.bitrateKbps, closeTo(127.7, 0.1));
    expect(result.bitrateKind, AudioInfoBitrateKind.streamAverage);
  });

  test('parses AAC ADTS frames and computes stream-average bitrate', () async {
    final bytes = _join([_adtsFrame(80), _adtsFrame(100)]);
    final result = await _analyze('audio.aac', bytes, 'aac');

    expect(result.codec, 'AAC-LC');
    expect(result.container, 'ADTS');
    expect(result.sampleRate, 44100);
    expect(result.bitsPerSample, isNull);
    expect(result.bitrateKbps, closeTo(30.94, 0.1));
    expect(result.bitrateKind, AudioInfoBitrateKind.streamAverage);
  });

  test(
    'distinguishes Vorbis nominal bitrate from Opus input and decode rates',
    () async {
      final vorbis = await _analyze(
        'wrong.mp3',
        _oggPage(_vorbisIdentification(), granule: 48000),
        'mp3',
      );
      expect(vorbis.codec, 'Vorbis');
      expect(vorbis.container, 'Ogg');
      expect(vorbis.sampleRate, 48000);
      expect(vorbis.bitrateKbps, 192);
      expect(vorbis.bitrateKind, AudioInfoBitrateKind.nominal);
      expect(vorbis.bitsPerSample, isNull);
      expect(vorbis.displayText, 'Vorbis / Ogg ・ 48 kHz / 192 kbps');

      final opusBytes = _join([
        _oggPage(_opusHead(inputSampleRate: 44100), sequence: 0),
        _oggPage(const [], granule: 48312, sequence: 1),
      ]);
      final opus = await _analyze('song.ogg', opusBytes, 'ogg');
      expect(opus.codec, 'Opus');
      expect(opus.sampleRate, 44100);
      expect(opus.decoderOutputSampleRate, 48000);
      expect(opus.bitsPerSample, isNull);
      expect(opus.bitrateKind, AudioInfoBitrateKind.fileEstimate);
      expect(opus.displayText, contains('44.1 kHz source / 48 kHz decode'));
      expect(opus.displayText, contains('~'));
    },
  );

  test('rejects Ogg pages with an invalid checksum', () async {
    final corruptPage = _oggPage(_vorbisIdentification());
    corruptPage[30] ^= 0x01;
    final result = await _analyze('corrupt.ogg', corruptPage, 'ogg');

    expect(result.status, AudioInfoStatus.failure);
  });

  test('distinguishes AAC and ALAC in MP4 sample entries', () async {
    final aac = await _analyze(
      'audio.m4a',
      _mp4File(
        entryType: 'mp4a',
        audioEntryChildren: [
          _mp4Box('esds', [0, 0, 0, 0, ..._aacDescriptors()]),
          _mp4Box('btrt', [..._u32be(0), ..._u32be(320000), ..._u32be(256000)]),
        ],
        sampleRate: 44100,
      ),
      'm4a',
    );
    expect(aac.codec, 'AAC-LC');
    expect(aac.container, 'MP4');
    expect(aac.sampleRate, 44100);
    expect(aac.bitsPerSample, isNull);
    expect(aac.bitrateKbps, 256);
    expect(aac.bitrateKind, AudioInfoBitrateKind.declaredAverage);
    expect(aac.displayText, 'AAC-LC / MP4 ・ 44.1 kHz / 256 kbps');

    final alac = await _analyze(
      'lossless.m4a',
      _mp4File(
        entryType: 'alac',
        audioEntryChildren: [
          _mp4Box('alac', [0, 0, 0, 0, ..._alacConfig()]),
        ],
        sampleRate: 96000,
      ),
      'm4a',
    );
    expect(alac.codec, 'ALAC');
    expect(alac.sampleRate, 96000);
    expect(alac.bitsPerSample, 24);
    expect(alac.bitrateKbps, 3000);
    expect(alac.bitrateKind, AudioInfoBitrateKind.declaredAverage);
  });

  test('reads supported WMA fields from ASF stream properties', () async {
    final result = await _analyze('audio.wma', _asfWmaFile(), 'wma');

    expect(result.status, AudioInfoStatus.success);
    expect(result.codec, 'WMA 2');
    expect(result.container, 'ASF');
    expect(result.sampleRate, 48000);
    expect(result.bitsPerSample, isNull);
    expect(result.bitrateKbps, 128);
    expect(result.bitrateKind, AudioInfoBitrateKind.declaredAverage);
  });

  test('rejects truncated headers and missing WAVE data chunks', () async {
    final truncated = await _analyze('bad.flac', [0x66, 0x4C, 0x61], 'flac');
    expect(truncated.status, AudioInfoStatus.failure);

    final missingData = _waveFile(format: _waveFormat(), includeData: false);
    final wave = await _analyze('incomplete.wav', missingData, 'wav');
    expect(wave.status, AudioInfoStatus.failure);
  });

  test('does not read large WAVE audio payload into memory', () async {
    final directory = await Directory.systemTemp.createTemp('large_wave_test');
    final file = File('${directory.path}/large.wav');
    final header = _waveFile(
      format: _waveFormat(sampleRate: 192000, channels: 2, bitsPerSample: 24),
      dataLength: 8 * 1024 * 1024,
      includeData: false,
    );
    final randomAccessFile = await file.open(mode: FileMode.write);
    await randomAccessFile.writeFrom(header);
    await randomAccessFile.setPosition(header.length + 8 * 1024 * 1024 - 1);
    await randomAccessFile.writeByte(0);
    await randomAccessFile.close();
    addTearDown(() => directory.delete(recursive: true));

    final result = await AudioInfoAnalyzer().request(
      songId: 99,
      path: file.path,
      extension: 'wav',
    );

    expect((await result.result).codec, 'PCM');
    expect(await file.length(), greaterThan(8 * 1024 * 1024));
  });
}

Future<AudioInfoResult> _analyze(
  String name,
  List<int> bytes,
  String extension,
) async {
  final directory = await Directory.systemTemp.createTemp('format_parser_test');
  final file = File('${directory.path}/$name');
  await file.writeAsBytes(bytes);
  addTearDown(() => directory.delete(recursive: true));
  final request = await AudioInfoAnalyzer().request(
    songId: name.hashCode,
    path: file.path,
    extension: extension,
  );
  return request.result;
}

Uint8List _waveFile({
  required Uint8List format,
  int dataLength = 16,
  bool includeData = true,
}) {
  final fmt = _riffChunk('fmt ', format);
  final data = includeData
      ? _riffChunk('data', List<int>.filled(dataLength, 0))
      : _join(['data'.codeUnits, _u32le(dataLength)]);
  final body = _join(['WAVE'.codeUnits, fmt, data]);
  return _join([
    'RIFF'.codeUnits,
    _u32le(body.length + (includeData ? 0 : dataLength)),
    body,
  ]);
}

Uint8List _waveFormat({
  int formatTag = 1,
  int sampleRate = 48000,
  int channels = 2,
  int bitsPerSample = 16,
}) {
  final blockAlign = channels * (bitsPerSample ~/ 8);
  return Uint8List.fromList([
    ..._u16le(formatTag),
    ..._u16le(channels),
    ..._u32le(sampleRate),
    ..._u32le(sampleRate * blockAlign),
    ..._u16le(blockAlign),
    ..._u16le(bitsPerSample),
  ]);
}

Uint8List _waveExtensibleFormat({
  required int sampleRate,
  required int channels,
  required int validBits,
  required int storedBits,
  required int subFormat,
}) {
  final blockAlign = channels * (storedBits ~/ 8);
  final guid = subFormat == 1
      ? [1, 0, 0, 0, 0, 0, 0x10, 0, 0x80, 0, 0, 0xAA, 0, 0x38, 0x9B, 0x71]
      : [3, 0, 0, 0, 0, 0, 0x10, 0, 0x80, 0, 0, 0xAA, 0, 0x38, 0x9B, 0x71];
  return Uint8List.fromList([
    ..._u16le(0xFFFE),
    ..._u16le(channels),
    ..._u32le(sampleRate),
    ..._u32le(sampleRate * blockAlign),
    ..._u16le(blockAlign),
    ..._u16le(storedBits),
    ..._u16le(22),
    ..._u16le(validBits),
    ..._u32le(3),
    ...guid,
  ]);
}

Uint8List _aiffFile() {
  const sampleRateBytes = [0x40, 0x0E, 0xAC, 0x44, 0, 0, 0, 0, 0, 0];
  final common = _join([_u16be(2), _u32be(44100), _u16be(16), sampleRateBytes]);
  final body = _join([
    'AIFF'.codeUnits,
    _aiffChunk('COMM', common),
    _aiffChunk('SSND', [..._u32be(0), ..._u32be(0), 0, 0, 0, 0]),
  ]);
  return _join(['FORM'.codeUnits, _u32be(body.length), body]);
}

Uint8List _aifcFile({String compression = 'sowt'}) {
  const sampleRateBytes = [0x40, 0x0E, 0xAC, 0x44, 0, 0, 0, 0, 0, 0];
  final common = _join([
    _u16be(2),
    _u32be(44100),
    _u16be(24),
    sampleRateBytes,
    compression.codeUnits,
    [0],
  ]);
  final body = _join([
    'AIFC'.codeUnits,
    _aiffChunk('COMM', common),
    _aiffChunk('SSND', [..._u32be(0), ..._u32be(0), 0, 0, 0, 0]),
  ]);
  return _join(['FORM'.codeUnits, _u32be(body.length), body]);
}

Uint8List _mp3Frame() {
  final frame = Uint8List(417);
  frame.setRange(0, 4, [0xFF, 0xFB, 0x90, 0x64]);
  return frame;
}

Uint8List _flacStreamInfo({
  int sampleRate = 96000,
  int bitsPerSample = 24,
  int totalSamples = 0,
  int trailingBytes = 0,
}) {
  final bytes = Uint8List(42 + trailingBytes);
  bytes.setRange(0, 4, [0x66, 0x4C, 0x61, 0x43]);
  bytes[4] = 0x80;
  bytes[7] = 34;
  const infoOffset = 8;
  bytes[infoOffset + 10] = sampleRate >> 12;
  bytes[infoOffset + 11] = (sampleRate >> 4) & 0xFF;
  bytes[infoOffset + 12] =
      ((sampleRate & 0x0F) << 4) | (((bitsPerSample - 1) >> 4) & 1);
  bytes[infoOffset + 13] =
      (((bitsPerSample - 1) & 0x0F) << 4) | ((totalSamples >> 32) & 0x0F);
  bytes[infoOffset + 14] = (totalSamples >> 24) & 0xFF;
  bytes[infoOffset + 15] = (totalSamples >> 16) & 0xFF;
  bytes[infoOffset + 16] = (totalSamples >> 8) & 0xFF;
  bytes[infoOffset + 17] = totalSamples & 0xFF;
  return bytes;
}

Uint8List _adtsFrame(int frameLength) {
  final bytes = Uint8List(frameLength);
  bytes.setRange(0, 7, [
    0xFF,
    0xF1,
    0x50,
    0x80 | ((frameLength >> 11) & 0x03),
    (frameLength >> 3) & 0xFF,
    ((frameLength & 0x07) << 5) | 0x1F,
    0xFC,
  ]);
  return bytes;
}

Uint8List _vorbisIdentification() {
  final bytes = Uint8List(30);
  bytes[0] = 1;
  bytes.setRange(1, 7, 'vorbis'.codeUnits);
  bytes.setRange(11, 12, [2]);
  bytes.setRange(12, 16, _u32le(48000));
  bytes.setRange(20, 24, _u32le(192000));
  bytes[29] = 1;
  return bytes;
}

Uint8List _opusHead({required int inputSampleRate}) {
  final bytes = Uint8List(19);
  bytes.setRange(0, 8, 'OpusHead'.codeUnits);
  bytes[8] = 1;
  bytes[9] = 2;
  bytes.setRange(10, 12, _u16le(312));
  bytes.setRange(12, 16, _u32le(inputSampleRate));
  return bytes;
}

Uint8List _oggPage(List<int> packet, {int granule = 0, int sequence = 0}) {
  final header = Uint8List(27);
  header.setRange(0, 4, 'OggS'.codeUnits);
  header.setRange(6, 14, _u64le(granule));
  header.setRange(14, 18, _u32le(1));
  header.setRange(18, 22, _u32le(sequence));
  header[26] = packet.isEmpty ? 0 : 1;
  final page = _join([
    header,
    if (packet.isNotEmpty) [packet.length],
    packet,
  ]);
  page.setRange(22, 26, _u32le(_oggCrc(page)));
  return page;
}

int _oggCrc(List<int> bytes) {
  var checksum = 0;
  for (final byte in bytes) {
    checksum ^= byte << 24;
    for (var bit = 0; bit < 8; bit++) {
      checksum = checksum & 0x80000000 != 0
          ? (checksum << 1) ^ 0x04C11DB7
          : checksum << 1;
      checksum &= 0xFFFFFFFF;
    }
  }
  return checksum;
}

Uint8List _mp4File({
  required String entryType,
  required List<Uint8List> audioEntryChildren,
  required int sampleRate,
}) {
  final audioEntry = _mp4Box(entryType, [
    ...List<int>.filled(6, 0),
    ..._u16be(1),
    ..._u16be(0),
    ..._u16be(0),
    ..._u32be(0),
    ..._u16be(2),
    ..._u16be(16),
    ..._u16be(0),
    ..._u16be(0),
    ..._u32be(sampleRate << 16),
    for (final child in audioEntryChildren) ...child,
  ]);
  final stsd = _mp4Box('stsd', [0, 0, 0, 0, ..._u32be(1), ...audioEntry]);
  final stbl = _mp4Box('stbl', stsd);
  final minf = _mp4Box('minf', stbl);
  final mdhd = _mp4Box('mdhd', [
    0,
    0,
    0,
    0,
    ..._u32be(0),
    ..._u32be(0),
    ..._u32be(sampleRate),
    ..._u32be(sampleRate * 10),
    ..._u16be(0),
    ..._u16be(0),
  ]);
  final hdlr = _mp4Box('hdlr', [
    0,
    0,
    0,
    0,
    ..._u32be(0),
    ...'soun'.codeUnits,
    ...List<int>.filled(12, 0),
    0,
  ]);
  final mdia = _mp4Box('mdia', [...mdhd, ...hdlr, ...minf]);
  final trak = _mp4Box('trak', mdia);
  final moov = _mp4Box('moov', trak);
  final ftyp = _mp4Box('ftyp', [
    ...'M4A '.codeUnits,
    ..._u32be(0),
    ...'M4A isom'.codeUnits,
  ]);
  return _join([ftyp, moov]);
}

Uint8List _aacDescriptors() {
  const audioSpecificConfig = [0x12, 0x10];
  final decoderSpecific = _mp4Descriptor(0x05, audioSpecificConfig);
  final decoderConfiguration = _mp4Descriptor(0x04, [
    0x40,
    0x15,
    0,
    0,
    0,
    ..._u32be(320000),
    ..._u32be(256000),
    ...decoderSpecific,
  ]);
  return _mp4Descriptor(0x03, [..._u16be(1), 0, ...decoderConfiguration]);
}

Uint8List _alacConfig() {
  return Uint8List.fromList([
    ..._u32be(4096),
    0,
    24,
    0,
    0,
    0,
    2,
    ..._u16be(0),
    ..._u32be(0),
    ..._u32be(3000000),
    ..._u32be(96000),
  ]);
}

Uint8List _asfWmaFile() {
  const headerGuid = [
    0x30,
    0x26,
    0xB2,
    0x75,
    0x8E,
    0x66,
    0xCF,
    0x11,
    0xA6,
    0xD9,
    0x00,
    0xAA,
    0x00,
    0x62,
    0xCE,
    0x6C,
  ];
  const streamPropertiesGuid = [
    0x91,
    0x07,
    0xDC,
    0xB7,
    0xB7,
    0xA9,
    0xCF,
    0x11,
    0x8E,
    0xE6,
    0x00,
    0xC0,
    0x0C,
    0x20,
    0x53,
    0x65,
  ];
  const audioStreamGuid = [
    0x40,
    0x9E,
    0x69,
    0xF8,
    0x4D,
    0x5B,
    0xCF,
    0x11,
    0xA8,
    0xFD,
    0x00,
    0x80,
    0x5F,
    0x5C,
    0x44,
    0x2B,
  ];
  final waveFormat = [
    ..._u16le(0x0161),
    ..._u16le(2),
    ..._u32le(48000),
    ..._u32le(16000),
    ..._u16le(1),
    ..._u16le(16),
    ..._u16le(0),
  ];
  final properties = [
    ...audioStreamGuid,
    ...List<int>.filled(16, 0),
    ...List<int>.filled(8, 0),
    ..._u32le(waveFormat.length),
    ..._u32le(0),
    ..._u16le(1),
    ..._u32le(0),
    ...waveFormat,
  ];
  final object = [
    ...streamPropertiesGuid,
    ..._u64le(24 + properties.length),
    ...properties,
  ];
  return Uint8List.fromList([
    ...headerGuid,
    ..._u64le(30 + object.length),
    ..._u32le(1),
    1,
    2,
    ...object,
  ]);
}

Uint8List _riffChunk(String id, List<int> payload) => _join([
  id.codeUnits,
  _u32le(payload.length),
  payload,
  if (payload.length.isOdd) [0],
]);

Uint8List _aiffChunk(String id, List<int> payload) => _join([
  id.codeUnits,
  _u32be(payload.length),
  payload,
  if (payload.length.isOdd) [0],
]);

Uint8List _mp4Box(String type, List<int> payload) =>
    _join([_u32be(payload.length + 8), type.codeUnits, payload]);

Uint8List _mp4Descriptor(int tag, List<int> payload) {
  final length = <int>[];
  var remaining = payload.length;
  final groups = <int>[remaining & 0x7F];
  remaining >>= 7;
  while (remaining > 0) {
    groups.insert(0, (remaining & 0x7F) | 0x80);
    remaining >>= 7;
  }
  length.addAll(groups);
  return Uint8List.fromList([tag, ...length, ...payload]);
}

Uint8List _join(Iterable<List<int>> chunks) {
  final builder = BytesBuilder(copy: false);
  for (final chunk in chunks) {
    builder.add(chunk);
  }
  return builder.takeBytes();
}

List<int> _u16le(int value) => [value & 0xFF, (value >> 8) & 0xFF];

List<int> _u32le(int value) => [
  value & 0xFF,
  (value >> 8) & 0xFF,
  (value >> 16) & 0xFF,
  (value >> 24) & 0xFF,
];

List<int> _u64le(int value) => [
  ..._u32le(value & 0xFFFFFFFF),
  ..._u32le(value >> 32),
];

List<int> _u16be(int value) => [(value >> 8) & 0xFF, value & 0xFF];

List<int> _u32be(int value) => [
  (value >> 24) & 0xFF,
  (value >> 16) & 0xFF,
  (value >> 8) & 0xFF,
  value & 0xFF,
];

List<int> _synchsafe(int value) => [
  (value >> 21) & 0x7F,
  (value >> 14) & 0x7F,
  (value >> 7) & 0x7F,
  value & 0x7F,
];
