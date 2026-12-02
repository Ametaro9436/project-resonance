import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'audio_info_models.dart';

typedef AudioInfoFileParser = Future<AudioInfoResult> Function(
  String path,
  String extension,
  AudioInfoCancellationToken cancellation,
);

const int _maxReadBytes = 4 * 1024 * 1024;
const int _maxSingleReadBytes = 1024 * 1024;

Future<AudioInfoResult> parseAudioFile(
  String path,
  String extension,
  AudioInfoCancellationToken cancellation,
) async {
  final file = File(path);
  final stat = await file.stat();
  cancellation.check();
  final randomAccessFile = await file.open();
  try {
    cancellation.check();
    final reader = _AudioReader(randomAccessFile, stat.size, cancellation);
    return await _dispatch(reader, extension.toLowerCase());
  } on AudioInfoAnalysisCancelledException {
    rethrow;
  } on _AudioReadLimitExceeded {
    return _failure(extension);
  } on FormatException {
    return _failure(extension);
  } on RangeError {
    return _failure(extension);
  } finally {
    await randomAccessFile.close();
  }
}

AudioInfoResult _failure(String extension) {
  return AudioInfoResult(status: AudioInfoStatus.failure, extension: extension);
}

AudioInfoResult _unsupported(
  String extension, {
  String? codec,
  String? container,
}) {
  return AudioInfoResult(
    status: AudioInfoStatus.unsupported,
    extension: extension,
    codec: codec,
    container: container,
  );
}

Future<AudioInfoResult> _dispatch(_AudioReader reader, String extension) async {
  final prefix = await reader.readAt(0, 16);
  if (prefix.length < 4) return _failure(extension);
  if (_startsWithAscii(prefix, 0, 'fLaC')) {
    return _parseFlac(reader, extension, 0);
  }
  if (_startsWithAscii(prefix, 0, 'ID3')) {
    final audioOffset = await _id3AudioOffset(reader, prefix);
    if (audioOffset == null) return _failure(extension);
    final signature = await reader.readAt(audioOffset, 4);
    if (_startsWithAscii(signature, 0, 'fLaC')) {
      return _parseFlac(reader, extension, audioOffset);
    }
    final audioHeader = await reader.readAt(audioOffset, 4);
    if (_isMpegAudioHeader(audioHeader, 0)) {
      return _parseMpegAudio(reader, extension, audioOffset);
    }
    if (_isAdtsHeader(audioHeader, 0)) {
      return _parseAdts(reader, extension, audioOffset);
    }
    return _unsupported(extension, container: 'ID3');
  }
  if (_startsWithAscii(prefix, 0, 'RIFF') ||
      _startsWithAscii(prefix, 0, 'RF64')) {
    return _parseWave(reader, extension);
  }
  if (_startsWithAscii(prefix, 0, 'FORM')) {
    return _parseAiff(reader, extension);
  }
  if (_startsWithAscii(prefix, 0, 'OggS')) {
    return _parseOgg(reader, extension);
  }
  if (_startsWithBytes(prefix, _asfHeaderGuid)) {
    return _parseAsf(reader, extension);
  }
  if (await _hasMp4FileType(reader)) {
    return _parseMp4(reader, extension);
  }
  if (_isAdtsHeader(prefix, 0)) {
    return _parseAdts(reader, extension, 0);
  }
  if (_isMpegAudioHeader(prefix, 0)) {
    return _parseMpegAudio(reader, extension, 0);
  }
  return _unsupported(extension);
}

class _AudioReader {
  _AudioReader(this.file, this.length, this.cancellation);

  final RandomAccessFile file;
  final int length;
  final AudioInfoCancellationToken cancellation;
  int _bytesRead = 0;

  Future<Uint8List> readAt(int offset, int requestedLength) async {
    cancellation.check();
    if (offset < 0 || requestedLength < 0) {
      throw const FormatException('Invalid audio metadata offset.');
    }
    if (offset >= length || requestedLength == 0) return Uint8List(0);

    final available = length - offset;
    final readLength = math.min(requestedLength, available).toInt();
    if (_bytesRead + readLength > _maxReadBytes) {
      throw const _AudioReadLimitExceeded();
    }
    _bytesRead += readLength;
    final builder = BytesBuilder(copy: false);
    var position = offset;
    var remaining = readLength;
    while (remaining > 0) {
      cancellation.check();
      final chunkLength = math.min(remaining, _maxSingleReadBytes).toInt();
      await file.setPosition(position);
      final chunk = await file.read(chunkLength);
      if (chunk.isEmpty) break;
      builder.add(chunk);
      position += chunk.length;
      remaining -= chunk.length;
      if (chunk.length < chunkLength) break;
    }
    cancellation.check();
    return builder.takeBytes();
  }
}

class _AudioReadLimitExceeded implements Exception {
  const _AudioReadLimitExceeded();
}

Future<int?> _id3AudioOffset(_AudioReader reader, List<int> prefix) async {
  final header = prefix.length >= 10 ? prefix : await reader.readAt(0, 10);
  if (header.length < 10 ||
      header[3] == 0xFF ||
      header.sublist(6, 10).any((byte) => byte & 0x80 != 0)) {
    return null;
  }
  final tagSize =
      (header[6] << 21) | (header[7] << 14) | (header[8] << 7) | header[9];
  final offset = 10 + tagSize;
  return offset < reader.length ? offset : null;
}

Future<AudioInfoResult> _parseFlac(
  _AudioReader reader,
  String extension,
  int offset,
) async {
  final signature = await reader.readAt(offset, 4);
  if (!_startsWithAscii(signature, 0, 'fLaC')) return _failure(extension);

  var sampleRate = 0;
  var bitsPerSample = 0;
  var channels = 0;
  var totalSamples = 0;
  var found = false;
  var isLast = false;
  var position = offset + 4;
  for (var blockIndex = 0; blockIndex < 128 && !isLast; blockIndex++) {
    reader.cancellation.check();
    final header = await reader.readAt(position, 4);
    if (header.length != 4) break;
    isLast = (header[0] & 0x80) != 0;
    final blockType = header[0] & 0x7F;
    final blockLength = (header[1] << 16) | (header[2] << 8) | header[3];
    position += 4;

    if (blockType == 0 && blockLength >= 34) {
      final info = await reader.readAt(position, 34);
      if (info.length != 34) return _failure(extension);
      sampleRate = (info[10] << 12) | (info[11] << 4) | (info[12] >> 4);
      channels = ((info[12] >> 1) & 0x07) + 1;
      bitsPerSample = (((info[12] & 0x01) << 4) | (info[13] >> 4)) + 1;
      totalSamples =
          ((info[13] & 0x0F) << 32) |
          (info[14] << 24) |
          (info[15] << 16) |
          (info[16] << 8) |
          info[17];
      found = sampleRate > 0 && bitsPerSample > 0;
      if (found) break;
    }
    position += blockLength;
    if (position > reader.length) return _failure(extension);
  }

  if (!found) return _failure(extension);
  final durationSeconds = totalSamples > 0 ? totalSamples / sampleRate : 0.0;
  final bitrate = durationSeconds > 0
      ? reader.length * 8 / durationSeconds / 1000
      : null;
  return AudioInfoResult(
    status: AudioInfoStatus.success,
    extension: extension,
    codec: 'FLAC',
    container: 'FLAC',
    sampleRate: sampleRate,
    bitsPerSample: bitsPerSample,
    channels: channels,
    bitrateKbps: bitrate,
    bitrateKind: bitrate == null ? null : AudioInfoBitrateKind.fileEstimate,
  );
}

Future<AudioInfoResult> _parseWave(
  _AudioReader reader,
  String extension,
) async {
  final header = await reader.readAt(0, 12);
  if (header.length < 12 || !_startsWithAscii(header, 8, 'WAVE')) {
    return _failure(extension);
  }
  if (_startsWithAscii(header, 0, 'RF64')) {
    return _unsupported(extension, container: 'RF64/WAVE');
  }
  final declaredLength = _u32le(header, 4) + 8;
  final end = math.min(reader.length, declaredLength).toInt();
  var position = 12;
  Uint8List? format;
  var hasDataChunk = false;

  for (var count = 0; count < 128 && position + 8 <= end; count++) {
    reader.cancellation.check();
    final chunkHeader = await reader.readAt(position, 8);
    if (chunkHeader.length != 8) return _failure(extension);
    final chunkName = _ascii(chunkHeader, 0, 4);
    final chunkLength = _u32le(chunkHeader, 4);
    final payload = position + 8;
    if (chunkLength > end - payload) return _failure(extension);

    if (chunkName == 'fmt ') {
      if (chunkLength < 16) return _failure(extension);
      format = await reader.readAt(payload, math.min(chunkLength, 64).toInt());
    } else if (chunkName == 'data') {
      hasDataChunk = true;
      if (format != null) break;
    }
    position = payload + chunkLength + (chunkLength & 1);
  }

  if (!hasDataChunk || format == null || format.length < 16) {
    return _failure(extension);
  }
  var formatTag = _u16le(format, 0);
  final channels = _u16le(format, 2);
  final sampleRate = _u32le(format, 4);
  final blockAlign = _u16le(format, 12);
  final storedBits = _u16le(format, 14);
  var validBits = storedBits;

  if (formatTag == 0xFFFE) {
    if (format.length < 40 || _u16le(format, 16) < 22) {
      return _failure(extension);
    }
    validBits = _u16le(format, 18);
    final subformat = format.sublist(24, 40);
    const pcmGuid = <int>[
      1,
      0,
      0,
      0,
      0,
      0,
      0x10,
      0,
      0x80,
      0,
      0,
      0xAA,
      0,
      0x38,
      0x9B,
      0x71,
    ];
    const floatGuid = <int>[
      3,
      0,
      0,
      0,
      0,
      0,
      0x10,
      0,
      0x80,
      0,
      0,
      0xAA,
      0,
      0x38,
      0x9B,
      0x71,
    ];
    if (_bytesEqual(subformat, pcmGuid)) {
      formatTag = 1;
    } else if (_bytesEqual(subformat, floatGuid)) {
      formatTag = 3;
    } else {
      return _unsupported(extension, container: 'WAV');
    }
  }

  final codec = switch (formatTag) {
    1 => 'PCM',
    3 => 'IEEE Float',
    _ => null,
  };
  if (codec == null ||
      channels == 0 ||
      sampleRate == 0 ||
      storedBits == 0 ||
      blockAlign == 0 ||
      validBits == 0 ||
      validBits > storedBits) {
    return _failure(extension);
  }

  final bitrate = sampleRate * blockAlign * 8 / 1000;
  return AudioInfoResult(
    status: AudioInfoStatus.success,
    extension: extension,
    codec: codec,
    container: 'WAV',
    sampleRate: sampleRate,
    bitsPerSample: validBits,
    storedBitsPerSample: storedBits,
    channels: channels,
    bitrateKbps: bitrate,
    bitrateKind: AudioInfoBitrateKind.streamAverage,
  );
}

Future<AudioInfoResult> _parseAiff(
  _AudioReader reader,
  String extension,
) async {
  final header = await reader.readAt(0, 12);
  if (header.length < 12) return _failure(extension);
  final formType = _ascii(header, 8, 4);
  if (formType != 'AIFF' && formType != 'AIFC') return _failure(extension);
  final end = math.min(reader.length, _u32be(header, 4) + 8).toInt();
  var position = 12;
  Uint8List? common;
  var hasSoundData = false;

  for (var count = 0; count < 128 && position + 8 <= end; count++) {
    reader.cancellation.check();
    final chunkHeader = await reader.readAt(position, 8);
    if (chunkHeader.length != 8) return _failure(extension);
    final chunkName = _ascii(chunkHeader, 0, 4);
    final chunkLength = _u32be(chunkHeader, 4);
    final payload = position + 8;
    if (chunkLength > end - payload) return _failure(extension);
    if (chunkName == 'COMM') {
      if (chunkLength < 18) return _failure(extension);
      common = await reader.readAt(payload, math.min(chunkLength, 64).toInt());
    } else if (chunkName == 'SSND') {
      if (chunkLength < 8) return _failure(extension);
      hasSoundData = true;
      if (common != null) break;
    }
    position = payload + chunkLength + (chunkLength & 1);
  }

  if (!hasSoundData || common == null || common.length < 18) {
    return _failure(extension);
  }
  final channels = _u16be(common, 0);
  final storedBits = _u16be(common, 6);
  final sampleRate = _extended80ToInt(common, 8);
  var codec = 'PCM';
  var compressed = false;

  if (formType == 'AIFC') {
    if (common.length < 22) return _failure(extension);
    final compression = _ascii(common, 18, 4);
    codec = switch (compression) {
      'NONE' || 'twos' => 'PCM',
      'sowt' => 'PCM little-endian',
      'fl32' || 'FL32' => 'IEEE Float',
      'fl64' || 'FL64' => 'IEEE Float',
      'alaw' => 'A-law',
      'ulaw' => 'mu-law',
      'ima4' => 'IMA 4:1',
      _ => '',
    };
    if (codec.isEmpty) return _unsupported(extension, container: 'AIFC');
    compressed = codec == 'IMA 4:1';
  }

  if (channels == 0 || sampleRate <= 0 || storedBits == 0) {
    return _failure(extension);
  }
  final bitsPerSample = switch (codec) {
    'A-law' || 'mu-law' => 8,
    'IMA 4:1' => null,
    _ => storedBits,
  };
  final bitrate = compressed || bitsPerSample == null
      ? null
      : sampleRate * channels * bitsPerSample / 1000;
  return AudioInfoResult(
    status: AudioInfoStatus.success,
    extension: extension,
    codec: codec,
    container: formType,
    sampleRate: sampleRate,
    bitsPerSample: bitsPerSample,
    channels: channels,
    bitrateKbps: bitrate,
    bitrateKind: bitrate == null ? null : AudioInfoBitrateKind.streamAverage,
  );
}

Future<AudioInfoResult> _parseMpegAudio(
  _AudioReader reader,
  String extension,
  int offset,
) async {
  final scanLength = math.min(2 * 1024 * 1024, reader.length - offset).toInt();
  if (scanLength < 4) return _failure(extension);
  final bytes = await reader.readAt(offset, scanLength);
  var firstOffset = -1;
  _MpegFrameHeader? first;
  for (var index = 0; index + 4 <= bytes.length && index < 64 * 1024; index++) {
    reader.cancellation.check();
    final candidate = _parseMpegFrameHeader(bytes, index);
    if (candidate != null && candidate.frameLength > 0) {
      firstOffset = index;
      first = candidate;
      break;
    }
  }
  if (first == null || firstOffset < 0) return _failure(extension);

  final xing = _readXingAverage(bytes, firstOffset, first);
  double? bitrate;
  var bitrateKind = AudioInfoBitrateKind.sampledAverage;
  if (xing != null) {
    bitrate = xing;
    bitrateKind = AudioInfoBitrateKind.streamAverage;
  } else {
    var position = firstOffset;
    var totalBytes = 0;
    var totalSamples = 0;
    var frames = 0;
    while (position + 4 <= bytes.length && frames < 20000) {
      reader.cancellation.check();
      final frame = _parseMpegFrameHeader(bytes, position);
      if (frame == null ||
          frame.sampleRate != first.sampleRate ||
          frame.samplesPerFrame != first.samplesPerFrame ||
          frame.frameLength <= 0 ||
          position + frame.frameLength > bytes.length) {
        break;
      }
      totalBytes += frame.frameLength;
      totalSamples += frame.samplesPerFrame;
      frames++;
      position += frame.frameLength;
    }
    if (totalBytes > 0 && totalSamples > 0) {
      bitrate = totalBytes * 8 * first.sampleRate / totalSamples / 1000;
      final scannedThroughFile = offset + position >= reader.length;
      final trailingId3v1 =
          bytes.length - position == 128 &&
          _startsWithAscii(bytes, position, 'TAG');
      if (scannedThroughFile || trailingId3v1) {
        bitrateKind = AudioInfoBitrateKind.streamAverage;
      }
    }
  }

  final versionName = switch (first.version) {
    3 => 'MPEG-1',
    2 => 'MPEG-2',
    _ => 'MPEG-2.5',
  };
  return AudioInfoResult(
    status: AudioInfoStatus.success,
    extension: extension,
    codec: 'MP3 ($versionName Layer III)',
    container: 'MPEG Audio',
    sampleRate: first.sampleRate,
    channels: first.channels,
    bitrateKbps: bitrate,
    bitrateKind: bitrate == null ? null : bitrateKind,
  );
}

class _MpegFrameHeader {
  const _MpegFrameHeader({
    required this.version,
    required this.sampleRate,
    required this.channels,
    required this.samplesPerFrame,
    required this.frameLength,
    required this.bitrateKbps,
    required this.crcBytes,
    required this.sideInformationBytes,
  });

  final int version;
  final int sampleRate;
  final int channels;
  final int samplesPerFrame;
  final int frameLength;
  final int bitrateKbps;
  final int crcBytes;
  final int sideInformationBytes;
}

bool _isMpegAudioHeader(List<int> bytes, int offset) =>
    _parseMpegFrameHeader(bytes, offset) != null;

_MpegFrameHeader? _parseMpegFrameHeader(List<int> bytes, int offset) {
  if (bytes.length < offset + 4 || bytes[offset] != 0xFF) return null;
  final header =
      (bytes[offset] << 24) |
      (bytes[offset + 1] << 16) |
      (bytes[offset + 2] << 8) |
      bytes[offset + 3];
  if ((header & 0xFFE00000) != 0xFFE00000) return null;
  final version = (header >> 19) & 0x03;
  final layer = (header >> 17) & 0x03;
  final protectionBit = (header >> 16) & 0x01;
  final bitrateIndex = (header >> 12) & 0x0F;
  final sampleRateIndex = (header >> 10) & 0x03;
  final padding = (header >> 9) & 0x01;
  final channelMode = (header >> 6) & 0x03;
  if (version == 1 ||
      layer != 1 ||
      sampleRateIndex == 3 ||
      bitrateIndex == 15) {
    return null;
  }

  const sampleRates = [44100, 48000, 32000];
  const mpeg1Layer3Rates = [
    0,
    32,
    40,
    48,
    56,
    64,
    80,
    96,
    112,
    128,
    160,
    192,
    224,
    256,
    320,
  ];
  const mpeg2Layer3Rates = [
    0,
    8,
    16,
    24,
    32,
    40,
    48,
    56,
    64,
    80,
    96,
    112,
    128,
    144,
    160,
  ];
  var sampleRate = sampleRates[sampleRateIndex];
  if (version == 2) {
    sampleRate ~/= 2;
  } else if (version == 0) {
    sampleRate ~/= 4;
  }
  final bitrateKbps = (version == 3
      ? mpeg1Layer3Rates
      : mpeg2Layer3Rates)[bitrateIndex];
  final samplesPerFrame = version == 3 ? 1152 : 576;
  final frameLength = bitrateKbps == 0
      ? 0
      : ((version == 3 ? 144 : 72) * bitrateKbps * 1000 ~/ sampleRate) +
            padding;
  final channels = channelMode == 3 ? 1 : 2;
  final sideInformationBytes = version == 3
      ? (channels == 1 ? 17 : 32)
      : (channels == 1 ? 9 : 17);
  return _MpegFrameHeader(
    version: version,
    sampleRate: sampleRate,
    channels: channels,
    samplesPerFrame: samplesPerFrame,
    frameLength: frameLength,
    bitrateKbps: bitrateKbps,
    crcBytes: protectionBit == 0 ? 2 : 0,
    sideInformationBytes: sideInformationBytes,
  );
}

double? _readXingAverage(
  List<int> bytes,
  int frameOffset,
  _MpegFrameHeader header,
) {
  if (header.frameLength <= 0) return null;
  final xingOffset =
      frameOffset + 4 + header.crcBytes + header.sideInformationBytes;
  if (xingOffset + 8 > bytes.length ||
      (!_startsWithAscii(bytes, xingOffset, 'Xing') &&
          !_startsWithAscii(bytes, xingOffset, 'Info'))) {
    return null;
  }
  final flags = _u32be(bytes, xingOffset + 4);
  var position = xingOffset + 8;
  var frames = 0;
  var byteCount = 0;
  if (flags & 0x01 != 0) {
    if (position + 4 > bytes.length) return null;
    frames = _u32be(bytes, position);
    position += 4;
  }
  if (flags & 0x02 != 0) {
    if (position + 4 > bytes.length) return null;
    byteCount = _u32be(bytes, position);
  }
  if (frames == 0 || byteCount == 0) return null;
  final seconds = frames * header.samplesPerFrame / header.sampleRate;
  return seconds <= 0 ? null : byteCount * 8 / seconds / 1000;
}

Future<AudioInfoResult> _parseAdts(
  _AudioReader reader,
  String extension,
  int offset,
) async {
  final scanLength = math.min(2 * 1024 * 1024, reader.length - offset).toInt();
  if (scanLength < 7) return _failure(extension);
  final bytes = await reader.readAt(offset, scanLength);
  var firstOffset = -1;
  _AdtsFrameHeader? first;
  for (var index = 0; index + 7 <= bytes.length && index < 64 * 1024; index++) {
    reader.cancellation.check();
    final candidate = _parseAdtsFrameHeader(bytes, index);
    if (candidate != null) {
      firstOffset = index;
      first = candidate;
      break;
    }
  }
  if (first == null || firstOffset < 0) return _failure(extension);

  var position = firstOffset;
  var totalBytes = 0;
  var totalSamples = 0;
  var frames = 0;
  while (position + 7 <= bytes.length && frames < 20000) {
    reader.cancellation.check();
    final frame = _parseAdtsFrameHeader(bytes, position);
    if (frame == null ||
        frame.sampleRate != first.sampleRate ||
        frame.objectType != first.objectType ||
        frame.frameLength <= 0 ||
        position + frame.frameLength > bytes.length) {
      break;
    }
    totalBytes += frame.frameLength;
    totalSamples += frame.samplesPerFrame;
    frames++;
    position += frame.frameLength;
  }
  if (frames == 0 || totalSamples == 0) return _failure(extension);

  final bitrate = totalBytes * 8 * first.sampleRate / totalSamples / 1000;
  final complete = offset + position >= reader.length;
  final codecName = switch (first.objectType) {
    1 => 'AAC Main',
    2 => 'AAC-LC',
    3 => 'AAC SSR',
    4 => 'AAC LTP',
    _ => 'AAC (object type ${first.objectType})',
  };
  return AudioInfoResult(
    status: AudioInfoStatus.success,
    extension: extension,
    codec: codecName,
    container: 'ADTS',
    sampleRate: first.sampleRate,
    channels: first.channels,
    bitrateKbps: bitrate,
    bitrateKind: complete
        ? AudioInfoBitrateKind.streamAverage
        : AudioInfoBitrateKind.sampledAverage,
  );
}

class _AdtsFrameHeader {
  const _AdtsFrameHeader({
    required this.objectType,
    required this.sampleRate,
    required this.channels,
    required this.frameLength,
    required this.samplesPerFrame,
  });

  final int objectType;
  final int sampleRate;
  final int? channels;
  final int frameLength;
  final int samplesPerFrame;
}

bool _isAdtsHeader(List<int> bytes, int offset) =>
    _parseAdtsFrameHeader(bytes, offset) != null;

_AdtsFrameHeader? _parseAdtsFrameHeader(List<int> bytes, int offset) {
  if (bytes.length < offset + 7 ||
      bytes[offset] != 0xFF ||
      bytes[offset + 1] & 0xF6 != 0xF0) {
    return null;
  }
  final objectType = ((bytes[offset + 2] >> 6) & 0x03) + 1;
  final sampleRateIndex = (bytes[offset + 2] >> 2) & 0x0F;
  const sampleRates = [
    96000,
    88200,
    64000,
    48000,
    44100,
    32000,
    24000,
    22050,
    16000,
    12000,
    11025,
    8000,
    7350,
  ];
  if (sampleRateIndex >= sampleRates.length) return null;
  final channels =
      ((bytes[offset + 2] & 0x01) << 2) | ((bytes[offset + 3] >> 6) & 0x03);
  final frameLength =
      ((bytes[offset + 3] & 0x03) << 11) |
      (bytes[offset + 4] << 3) |
      (bytes[offset + 5] >> 5);
  final headerLength = bytes[offset + 1] & 0x01 == 1 ? 7 : 9;
  final rawDataBlocks = (bytes[offset + 6] & 0x03) + 1;
  if (frameLength < headerLength) return null;
  return _AdtsFrameHeader(
    objectType: objectType,
    sampleRate: sampleRates[sampleRateIndex],
    channels: channels == 0 ? null : channels,
    frameLength: frameLength,
    samplesPerFrame: rawDataBlocks * 1024,
  );
}

Future<AudioInfoResult> _parseOgg(_AudioReader reader, String extension) async {
  final firstPage = await _readOggPage(reader, 0);
  if (firstPage == null) return _failure(extension);
  final packet = firstPage.firstPacket;
  if (_startsWithAscii(packet, 0, '\x01vorbis')) {
    if (packet.length < 30) return _failure(extension);
    final channels = packet[11];
    final sampleRate = _u32le(packet, 12);
    final nominalBits = _s32le(packet, 20);
    if (channels == 0 || sampleRate == 0) return _failure(extension);
    double? bitrate;
    var bitrateKind = AudioInfoBitrateKind.nominal;
    if (nominalBits > 0) {
      bitrate = nominalBits / 1000;
    } else {
      final granule = await _lastOggGranule(reader);
      if (granule != null && granule > 0) {
        bitrate = reader.length * 8 / (granule / sampleRate) / 1000;
        bitrateKind = AudioInfoBitrateKind.fileEstimate;
      }
    }
    return AudioInfoResult(
      status: AudioInfoStatus.success,
      extension: extension,
      codec: 'Vorbis',
      container: 'Ogg',
      sampleRate: sampleRate,
      channels: channels,
      bitrateKbps: bitrate,
      bitrateKind: bitrate == null ? null : bitrateKind,
    );
  }
  if (_startsWithAscii(packet, 0, 'OpusHead')) {
    if (packet.length < 19) return _failure(extension);
    final channels = packet[9];
    final preSkip = _u16le(packet, 10);
    final inputRate = _u32le(packet, 12);
    if (channels == 0) return _failure(extension);
    final granule = await _lastOggGranule(reader);
    final samples = granule == null ? 0 : granule - preSkip;
    final bitrate = samples > 0
        ? reader.length * 8 / (samples / 48000) / 1000
        : null;
    return AudioInfoResult(
      status: AudioInfoStatus.success,
      extension: extension,
      codec: 'Opus',
      container: 'Ogg',
      sampleRate: inputRate == 0 ? null : inputRate,
      decoderOutputSampleRate: 48000,
      channels: channels,
      bitrateKbps: bitrate,
      bitrateKind: bitrate == null ? null : AudioInfoBitrateKind.fileEstimate,
    );
  }
  return _unsupported(extension, container: 'Ogg');
}

class _OggPage {
  const _OggPage(this.firstPacket);

  final Uint8List firstPacket;
}

Future<_OggPage?> _readOggPage(_AudioReader reader, int offset) async {
  final header = await reader.readAt(offset, 27);
  if (header.length < 27 ||
      !_startsWithAscii(header, 0, 'OggS') ||
      header[4] != 0) {
    return null;
  }
  final segmentCount = header[26];
  final lacing = await reader.readAt(offset + 27, segmentCount);
  if (lacing.length != segmentCount) return null;
  var pageLength = 27 + segmentCount;
  var packetLength = 0;
  var packetComplete = false;
  for (final segmentLength in lacing) {
    pageLength += segmentLength;
    if (!packetComplete) {
      packetLength += segmentLength;
      if (segmentLength < 255) packetComplete = true;
    }
  }
  if (!packetComplete || packetLength > 64 * 1024) return null;
  final page = await reader.readAt(offset, pageLength);
  if (page.length != pageLength || _u32le(page, 22) != _oggPageChecksum(page)) {
    return null;
  }
  final pagePayloadStart = 27 + segmentCount;
  return _OggPage(
    page.sublist(pagePayloadStart, pagePayloadStart + packetLength),
  );
}

Future<int?> _lastOggGranule(_AudioReader reader) async {
  final scanLength = math.min(64 * 1024, reader.length).toInt();
  final offset = reader.length - scanLength;
  final tail = await reader.readAt(offset, scanLength);
  var candidatesChecked = 0;
  for (var index = tail.length - 27; index >= 0; index--) {
    if (!_startsWithAscii(tail, index, 'OggS')) continue;
    if (tail[index + 4] != 0 || ++candidatesChecked > 32) continue;
    final segmentCount = tail[index + 26];
    final lacingStart = index + 27;
    final payloadStart = lacingStart + segmentCount;
    if (payloadStart > tail.length) continue;
    var pageLength = 27 + segmentCount;
    for (var segment = 0; segment < segmentCount; segment++) {
      pageLength += tail[lacingStart + segment];
    }
    if (index + pageLength > tail.length) continue;
    final page = tail.sublist(index, index + pageLength);
    if (_u32le(page, 22) != _oggPageChecksum(page)) continue;
    final granule = _u64le(page, 6);
    if (granule >= 0) return granule;
  }
  return null;
}

int _oggPageChecksum(List<int> page) {
  var checksum = 0;
  for (var index = 0; index < page.length; index++) {
    final byte = index >= 22 && index < 26 ? 0 : page[index];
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

Future<bool> _hasMp4FileType(_AudioReader reader) async {
  var position = 0;
  for (var count = 0; count < 32 && position + 8 <= reader.length; count++) {
    reader.cancellation.check();
    final box = await _readMp4Box(reader, position, reader.length);
    if (box == null) return false;
    if (box.type == 'ftyp') return true;
    position = box.end;
  }
  return false;
}

class _Mp4Box {
  const _Mp4Box({
    required this.type,
    required this.start,
    required this.payloadStart,
    required this.end,
  });

  final String type;
  final int start;
  final int payloadStart;
  final int end;
}

Future<_Mp4Box?> _readMp4Box(
  _AudioReader reader,
  int offset,
  int parentEnd,
) async {
  if (offset + 8 > parentEnd) return null;
  final header = await reader.readAt(offset, 8);
  if (header.length < 8) return null;
  final size32 = _u32be(header, 0);
  final type = _ascii(header, 4, 4);
  var headerLength = 8;
  var size = size32;
  if (size32 == 1) {
    final extendedSize = await reader.readAt(offset + 8, 8);
    if (extendedSize.length < 8) return null;
    size = _u64be(extendedSize, 0);
    headerLength = 16;
  } else if (size32 == 0) {
    size = parentEnd - offset;
  }
  if (size < headerLength || size > parentEnd - offset) return null;
  return _Mp4Box(
    type: type,
    start: offset,
    payloadStart: offset + headerLength,
    end: offset + size,
  );
}

Future<List<_Mp4Box>> _readMp4Children(
  _AudioReader reader,
  int start,
  int end, {
  int prefixLength = 0,
}) async {
  final children = <_Mp4Box>[];
  var position = start + prefixLength;
  for (var index = 0; index < 2048 && position + 8 <= end; index++) {
    final child = await _readMp4Box(reader, position, end);
    if (child == null) break;
    children.add(child);
    if (child.end <= position) {
      throw const FormatException('Invalid MP4 atom range.');
    }
    position = child.end;
  }
  return children;
}

Future<AudioInfoResult> _parseMp4(_AudioReader reader, String extension) async {
  var position = 0;
  var foundFileType = false;
  _Mp4Box? movie;
  for (var index = 0; index < 256 && position + 8 <= reader.length; index++) {
    reader.cancellation.check();
    final box = await _readMp4Box(reader, position, reader.length);
    if (box == null) break;
    if (box.type == 'ftyp') foundFileType = true;
    if (box.type == 'moov') movie = box;
    position = box.end;
  }
  if (!foundFileType || movie == null) {
    return _unsupported(extension, container: 'MP4');
  }

  final movieChildren = await _readMp4Children(
    reader,
    movie.payloadStart,
    movie.end,
  );
  for (final track in movieChildren.where((box) => box.type == 'trak')) {
    final trackResult = await _parseMp4Track(reader, track, extension);
    if (trackResult != null) return trackResult;
  }
  return _unsupported(extension, container: 'MP4');
}

Future<AudioInfoResult?> _parseMp4Track(
  _AudioReader reader,
  _Mp4Box track,
  String extension,
) async {
  final trackChildren = await _readMp4Children(
    reader,
    track.payloadStart,
    track.end,
  );
  final media = trackChildren.where((box) => box.type == 'mdia').firstOrNull;
  if (media == null) return null;
  final mediaChildren = await _readMp4Children(
    reader,
    media.payloadStart,
    media.end,
  );
  final handler = mediaChildren.where((box) => box.type == 'hdlr').firstOrNull;
  if (handler == null) return null;
  final handlerType = await reader.readAt(handler.payloadStart + 8, 4);
  if (_ascii(handlerType, 0, 4) != 'soun') return null;

  final mediaHeader = mediaChildren
      .where((box) => box.type == 'mdhd')
      .firstOrNull;
  final durationSeconds = mediaHeader == null
      ? null
      : await _mp4MediaDuration(reader, mediaHeader);
  final mediaInformation = mediaChildren
      .where((box) => box.type == 'minf')
      .firstOrNull;
  if (mediaInformation == null) return null;
  final informationChildren = await _readMp4Children(
    reader,
    mediaInformation.payloadStart,
    mediaInformation.end,
  );
  final sampleTable = informationChildren
      .where((box) => box.type == 'stbl')
      .firstOrNull;
  if (sampleTable == null) return null;
  final tableChildren = await _readMp4Children(
    reader,
    sampleTable.payloadStart,
    sampleTable.end,
  );
  final sampleDescription = tableChildren
      .where((box) => box.type == 'stsd')
      .firstOrNull;
  if (sampleDescription == null) return null;

  final descriptionHeader = await reader.readAt(
    sampleDescription.payloadStart,
    8,
  );
  if (descriptionHeader.length < 8) return _failure(extension);
  final entryCount = _u32be(descriptionHeader, 4);
  var position = sampleDescription.payloadStart + 8;
  for (var index = 0; index < math.min(entryCount, 16); index++) {
    reader.cancellation.check();
    final entry = await _readMp4Box(reader, position, sampleDescription.end);
    if (entry == null) return _failure(extension);
    final result = await _parseMp4AudioEntry(
      reader,
      entry,
      extension,
      durationSeconds,
    );
    if (result != null) return result;
    position = entry.end;
  }
  return null;
}

Future<double?> _mp4MediaDuration(_AudioReader reader, _Mp4Box box) async {
  final header = await reader.readAt(box.payloadStart, 32);
  if (header.length < 20) return null;
  final version = header[0];
  final scaleOffset = version == 1 ? 20 : 12;
  final durationOffset = version == 1 ? 24 : 16;
  final durationBytes = version == 1 ? 8 : 4;
  if (header.length < durationOffset + durationBytes) return null;
  final timescale = _u32be(header, scaleOffset);
  final duration = durationBytes == 8
      ? _u64be(header, durationOffset)
      : _u32be(header, durationOffset);
  if (timescale == 0 || duration == 0) return null;
  return duration / timescale;
}

Future<AudioInfoResult?> _parseMp4AudioEntry(
  _AudioReader reader,
  _Mp4Box entry,
  String extension,
  double? durationSeconds,
) async {
  final fixed = await reader.readAt(entry.payloadStart, 28);
  if (fixed.length < 28) return _failure(extension);
  final sampleEntryVersion = _u16be(fixed, 8);
  final channels = _u16be(fixed, 16);
  final entrySampleRate = _u32be(fixed, 24) >> 16;
  final extensionLength = switch (sampleEntryVersion) {
    0 => 0,
    1 => 16,
    2 => 36,
    _ => -1,
  };
  if (extensionLength < 0) return _unsupported(extension, container: 'MP4');
  final childrenStart = entry.payloadStart + 28 + extensionLength;
  if (childrenStart > entry.end) return _failure(extension);
  final childBoxes = await _readMp4Children(reader, childrenStart, entry.end);
  final bitrateBox = childBoxes.where((box) => box.type == 'btrt').firstOrNull;
  double? declaredBitrate;
  if (bitrateBox != null && bitrateBox.end - bitrateBox.payloadStart >= 12) {
    final data = await reader.readAt(bitrateBox.payloadStart, 12);
    final averageBitsPerSecond = _u32be(data, 8);
    if (averageBitsPerSecond > 0) {
      declaredBitrate = averageBitsPerSecond / 1000;
    }
  }

  if (entry.type == 'alac') {
    final config = childBoxes.where((box) => box.type == 'alac').firstOrNull;
    if (config == null) {
      return _unsupported(extension, codec: 'ALAC', container: 'MP4');
    }
    final configLength = config.end - config.payloadStart;
    final data = await reader.readAt(
      config.payloadStart,
      math.min(32, configLength).toInt(),
    );
    var configOffset = data.length >= 28 ? 4 : 0;
    if (data.length < configOffset + 24) return _failure(extension);
    final bitsPerSample = data[configOffset + 5];
    final configChannels = data[configOffset + 9];
    final averageBitrate = _u32be(data, configOffset + 16);
    final configSampleRate = _u32be(data, configOffset + 20);
    final bitrate = averageBitrate > 0
        ? averageBitrate / 1000
        : _estimateFileBitrate(reader.length, durationSeconds);
    final bitrateKind = averageBitrate > 0
        ? AudioInfoBitrateKind.declaredAverage
        : bitrate == null
        ? null
        : AudioInfoBitrateKind.fileEstimate;
    if (configSampleRate == 0 || bitsPerSample == 0) return _failure(extension);
    return AudioInfoResult(
      status: AudioInfoStatus.success,
      extension: extension,
      codec: 'ALAC',
      container: 'MP4',
      sampleRate: configSampleRate,
      bitsPerSample: bitsPerSample,
      channels: configChannels == 0 ? channels : configChannels,
      bitrateKbps: bitrate,
      bitrateKind: bitrateKind,
    );
  }

  if (entry.type != 'mp4a') {
    return _unsupported(extension, codec: entry.type, container: 'MP4');
  }
  final descriptor = childBoxes.where((box) => box.type == 'esds').firstOrNull;
  if (descriptor == null) {
    return _unsupported(
      extension,
      codec: 'MPEG-4 audio (unidentified)',
      container: 'MP4',
    );
  }
  final descriptorLength = descriptor.end - descriptor.payloadStart;
  final descriptorBytes = await reader.readAt(
    descriptor.payloadStart,
    math.min(descriptorLength, 64 * 1024).toInt(),
  );
  final esds = _parseEsds(descriptorBytes);
  if (esds == null) {
    return _unsupported(
      extension,
      codec: 'MPEG-4 audio (unidentified)',
      container: 'MP4',
    );
  }
  final sampleRate = esds.sampleRate ?? entrySampleRate;
  if (sampleRate <= 0) return _failure(extension);
  final bitrate =
      declaredBitrate ?? _estimateFileBitrate(reader.length, durationSeconds);
  final bitrateKind = declaredBitrate != null
      ? AudioInfoBitrateKind.declaredAverage
      : bitrate == null
      ? null
      : AudioInfoBitrateKind.fileEstimate;
  return AudioInfoResult(
    status: AudioInfoStatus.success,
    extension: extension,
    codec: esds.codec,
    container: 'MP4',
    sampleRate: sampleRate,
    decoderOutputSampleRate: esds.decoderOutputSampleRate,
    channels: channels,
    bitrateKbps: bitrate,
    bitrateKind: bitrateKind,
  );
}

double? _estimateFileBitrate(int fileLength, double? durationSeconds) {
  if (durationSeconds == null || durationSeconds <= 0) return null;
  return fileLength * 8 / durationSeconds / 1000;
}

class _EsdsInfo {
  const _EsdsInfo({
    required this.codec,
    this.sampleRate,
    this.decoderOutputSampleRate,
  });

  final String codec;
  final int? sampleRate;
  final int? decoderOutputSampleRate;
}

_EsdsInfo? _parseEsds(List<int> bytes) {
  if (bytes.length < 5) return null;
  int? objectType;
  int? audioObjectType;
  int? sampleRate;
  int? outputSampleRate;

  void scan(int start, int end, int depth) {
    if (depth > 4) return;
    var position = start;
    while (position < end) {
      final tag = bytes[position++];
      var length = 0;
      var lengthBytes = 0;
      var more = true;
      while (more && position < end && lengthBytes < 4) {
        final value = bytes[position++];
        length = (length << 7) | (value & 0x7F);
        more = value & 0x80 != 0;
        lengthBytes++;
      }
      if (more || length > end - position) return;
      final payloadStart = position;
      final payloadEnd = position + length;
      if (tag == 0x03 && length >= 3) {
        var childStart = payloadStart + 3;
        final flags = bytes[payloadStart + 2];
        if (flags & 0x80 != 0) childStart += 2;
        if (flags & 0x40 != 0 && childStart < payloadEnd) {
          childStart += 1 + bytes[childStart];
        }
        if (flags & 0x20 != 0) childStart += 2;
        if (childStart <= payloadEnd) scan(childStart, payloadEnd, depth + 1);
      } else if (tag == 0x04 && length >= 13) {
        objectType = bytes[payloadStart];
        scan(payloadStart + 13, payloadEnd, depth + 1);
      } else if (tag == 0x05) {
        final asc = _parseAudioSpecificConfig(
          bytes.sublist(payloadStart, payloadEnd),
        );
        if (asc != null) {
          audioObjectType = asc.objectType;
          sampleRate = asc.sampleRate;
          outputSampleRate = asc.outputSampleRate;
        }
      }
      position = payloadEnd;
    }
  }

  scan(4, bytes.length, 0);
  if (objectType == null) return null;
  final codec = switch (objectType) {
    0x40 || 0x66 || 0x67 || 0x68 => switch (audioObjectType) {
      2 => 'AAC-LC',
      5 => 'HE-AAC',
      29 => 'HE-AACv2',
      null => 'AAC',
      _ => 'AAC (object type $audioObjectType)',
    },
    0x69 || 0x6B => 'MP3',
    _ => '',
  };
  if (codec.isEmpty) return null;
  return _EsdsInfo(
    codec: codec,
    sampleRate: sampleRate,
    decoderOutputSampleRate: outputSampleRate,
  );
}

class _AudioSpecificConfig {
  const _AudioSpecificConfig({
    required this.objectType,
    required this.sampleRate,
    this.outputSampleRate,
  });

  final int objectType;
  final int sampleRate;
  final int? outputSampleRate;
}

_AudioSpecificConfig? _parseAudioSpecificConfig(List<int> bytes) {
  final bits = _BitReader(bytes);
  var objectType = bits.read(5);
  if (objectType == 31) objectType = 32 + bits.read(6);
  final signaledObjectType = objectType;
  final frequencyIndex = bits.read(4);
  final sampleRate = _aacSampleRate(bits, frequencyIndex);
  if (sampleRate == null) return null;
  bits.read(4);

  int? outputSampleRate;
  if (objectType == 5 || objectType == 29) {
    final extensionFrequencyIndex = bits.read(4);
    outputSampleRate = _aacSampleRate(bits, extensionFrequencyIndex);
    if (outputSampleRate == null) return null;
    objectType = bits.read(5);
  }
  return _AudioSpecificConfig(
    objectType: signaledObjectType,
    sampleRate: sampleRate,
    outputSampleRate: outputSampleRate,
  );
}

int? _aacSampleRate(_BitReader bits, int frequencyIndex) {
  const sampleRates = [
    96000,
    88200,
    64000,
    48000,
    44100,
    32000,
    24000,
    22050,
    16000,
    12000,
    11025,
    8000,
    7350,
  ];
  if (frequencyIndex == 15) return bits.read(24);
  if (frequencyIndex >= sampleRates.length) return null;
  return sampleRates[frequencyIndex];
}

class _BitReader {
  _BitReader(this.bytes);

  final List<int> bytes;
  int _position = 0;

  int read(int count) {
    if (count < 0 || count > 32 || _position + count > bytes.length * 8) {
      throw const FormatException('Truncated audio-specific configuration.');
    }
    var result = 0;
    for (var index = 0; index < count; index++) {
      final byte = bytes[_position >> 3];
      final bit = (byte >> (7 - (_position & 7))) & 1;
      result = (result << 1) | bit;
      _position++;
    }
    return result;
  }
}

Future<AudioInfoResult> _parseAsf(_AudioReader reader, String extension) async {
  final header = await reader.readAt(0, 30);
  if (header.length < 30 ||
      !_startsWithBytes(header, _asfHeaderGuid) ||
      _u64le(header, 16) < 30) {
    return _failure(extension);
  }
  final objectCount = _u32le(header, 24);
  var position = 30;
  for (var index = 0; index < math.min(objectCount, 128); index++) {
    reader.cancellation.check();
    final objectHeader = await reader.readAt(position, 24);
    if (objectHeader.length < 24) return _failure(extension);
    final objectSize = _u64le(objectHeader, 16);
    if (objectSize < 24 || objectSize > reader.length - position) {
      return _failure(extension);
    }
    if (_startsWithBytes(objectHeader, _asfStreamPropertiesGuid)) {
      final properties = await reader.readAt(position + 24, 54 + 18);
      if (properties.length < 54 + 18 ||
          !_startsWithBytes(properties, _asfAudioStreamGuid)) {
        position += objectSize;
        continue;
      }
      final dataSize = _u32le(properties, 40);
      if (dataSize < 18 || 54 + dataSize > objectSize - 24) {
        return _failure(extension);
      }
      final formatOffset = 54;
      final formatTag = _u16le(properties, formatOffset);
      final channels = _u16le(properties, formatOffset + 2);
      final sampleRate = _u32le(properties, formatOffset + 4);
      final averageBytesPerSecond = _u32le(properties, formatOffset + 8);
      final storedBits = _u16le(properties, formatOffset + 14);
      final codec = switch (formatTag) {
        0x0160 => 'WMA',
        0x0161 => 'WMA 2',
        0x0162 => 'WMA Pro',
        0x0163 => 'WMA Lossless',
        _ => '',
      };
      if (codec.isEmpty || channels == 0 || sampleRate == 0) {
        return _unsupported(extension, container: 'ASF');
      }
      final bitrate = averageBytesPerSecond == 0
          ? null
          : averageBytesPerSecond * 8 / 1000;
      return AudioInfoResult(
        status: AudioInfoStatus.success,
        extension: extension,
        codec: codec,
        container: 'ASF',
        sampleRate: sampleRate,
        bitsPerSample: formatTag == 0x0163 && storedBits > 0
            ? storedBits
            : null,
        channels: channels,
        bitrateKbps: bitrate,
        bitrateKind: bitrate == null
            ? null
            : AudioInfoBitrateKind.declaredAverage,
      );
    }
    position += objectSize;
  }
  return _unsupported(extension, codec: 'WMA', container: 'ASF');
}

const _asfHeaderGuid = <int>[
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
const _asfStreamPropertiesGuid = <int>[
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
const _asfAudioStreamGuid = <int>[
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

bool _startsWithAscii(List<int> bytes, int offset, String value) {
  if (offset < 0 || bytes.length < offset + value.length) return false;
  for (var index = 0; index < value.length; index++) {
    if (bytes[offset + index] != value.codeUnitAt(index)) return false;
  }
  return true;
}

bool _startsWithBytes(List<int> bytes, List<int> value) {
  if (bytes.length < value.length) return false;
  for (var index = 0; index < value.length; index++) {
    if (bytes[index] != value[index]) return false;
  }
  return true;
}

bool _bytesEqual(List<int> first, List<int> second) {
  if (first.length != second.length) return false;
  for (var index = 0; index < first.length; index++) {
    if (first[index] != second[index]) return false;
  }
  return true;
}

String _ascii(List<int> bytes, int offset, int length) {
  if (offset < 0 || bytes.length < offset + length) {
    throw const FormatException('Truncated audio metadata.');
  }
  return String.fromCharCodes(bytes.sublist(offset, offset + length));
}

int _u16le(List<int> bytes, int offset) =>
    bytes[offset] | (bytes[offset + 1] << 8);

int _u32le(List<int> bytes, int offset) =>
    bytes[offset] |
    (bytes[offset + 1] << 8) |
    (bytes[offset + 2] << 16) |
    (bytes[offset + 3] << 24);

int _u16be(List<int> bytes, int offset) =>
    (bytes[offset] << 8) | bytes[offset + 1];

int _u32be(List<int> bytes, int offset) =>
    (bytes[offset] << 24) |
    (bytes[offset + 1] << 16) |
    (bytes[offset + 2] << 8) |
    bytes[offset + 3];

int _s32le(List<int> bytes, int offset) {
  final value = _u32le(bytes, offset);
  return value >= 0x80000000 ? value - 0x100000000 : value;
}

int _u64le(List<int> bytes, int offset) {
  var value = BigInt.zero;
  for (var index = 7; index >= 0; index--) {
    value = (value << 8) | BigInt.from(bytes[offset + index]);
  }
  return _toSignedInt(value);
}

int _u64be(List<int> bytes, int offset) {
  var value = BigInt.zero;
  for (var index = 0; index < 8; index++) {
    value = (value << 8) | BigInt.from(bytes[offset + index]);
  }
  return _toSignedInt(value);
}

int _toSignedInt(BigInt value) {
  if (value > BigInt.from(0x7FFFFFFFFFFFFFFF)) return -1;
  return value.toInt();
}

int _extended80ToInt(List<int> bytes, int offset) {
  final sign = (bytes[offset] & 0x80) != 0 ? -1 : 1;
  final exponent = ((bytes[offset] & 0x7F) << 8) | bytes[offset + 1];
  if (exponent == 0x7FFF) return 0;
  var mantissa = BigInt.zero;
  for (var index = 2; index < 10; index++) {
    mantissa = (mantissa << 8) | BigInt.from(bytes[offset + index]);
  }
  if (exponent == 0 && mantissa == BigInt.zero) return 0;
  final upper = (mantissa >> 32).toInt();
  final lower = (mantissa & BigInt.from(0xFFFFFFFF)).toInt();
  final fraction = upper / 2147483648 + lower / 9223372036854775808.0;
  return (sign * fraction * math.pow(2, exponent - 16383)).round();
}
