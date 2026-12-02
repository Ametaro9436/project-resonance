import 'dart:io';

enum AudioInfoStatus { unselected, loading, success, unsupported, failure }

enum AudioInfoRequestDisposition { started, shared, cached }

enum AudioInfoBitrateKind {
  streamAverage,
  sampledAverage,
  declaredAverage,
  nominal,
  fileEstimate,
}

class AudioInfoResult {
  const AudioInfoResult({
    required this.status,
    required this.extension,
    this.codec,
    this.container,
    this.sampleRate,
    this.decoderOutputSampleRate,
    this.bitsPerSample,
    this.storedBitsPerSample,
    this.channels,
    this.bitrateKbps,
    this.bitrateKind,
  });

  final AudioInfoStatus status;
  final String extension;
  final String? codec;
  final String? container;
  final int? sampleRate;
  final int? decoderOutputSampleRate;
  final int? bitsPerSample;
  final int? storedBitsPerSample;
  final int? channels;
  final double? bitrateKbps;
  final AudioInfoBitrateKind? bitrateKind;

  String get displayText {
    switch (status) {
      case AudioInfoStatus.success:
        final format = <String>[
          if (codec?.isNotEmpty ?? false) codec!,
          if ((container?.isNotEmpty ?? false) &&
              container!.toLowerCase() != codec?.toLowerCase())
            container!,
        ].join(' / ');
        final details = <String>[
          if (bitsPerSample != null)
            '$bitsPerSample bit'
                '${storedBitsPerSample != null && storedBitsPerSample != bitsPerSample ? ' ($storedBitsPerSample stored)' : ''}',
          if (sampleRate != null)
            decoderOutputSampleRate != null &&
                    decoderOutputSampleRate != sampleRate
                ? '${_formatRate(sampleRate!)} kHz source / '
                      '${_formatRate(decoderOutputSampleRate!)} kHz decode'
                : '${_formatRate(sampleRate!)} kHz',
          if (sampleRate == null && decoderOutputSampleRate != null)
            '${_formatRate(decoderOutputSampleRate!)} kHz decode',
          if (bitrateKbps != null)
            '${bitrateKind == AudioInfoBitrateKind.fileEstimate || bitrateKind == AudioInfoBitrateKind.sampledAverage ? '~' : ''}'
                '${_formatBitrate(bitrateKbps!)} kbps',
        ];
        if (format.isEmpty && details.isEmpty) {
          return '${extension.toUpperCase()} ・ 音源情報を取得できません';
        }
        return [
          if (format.isNotEmpty) format,
          if (details.isNotEmpty) details.join(' / '),
        ].join(' ・ ');
      case AudioInfoStatus.unsupported:
        return '${extension.toUpperCase()} ・ 詳細情報未対応';
      case AudioInfoStatus.failure:
        return '${extension.toUpperCase()} ・ 音源情報を取得できません';
      case AudioInfoStatus.unselected:
        return '音源未選択';
      case AudioInfoStatus.loading:
        return '音源情報を確認中…';
    }
  }

  static String _formatRate(int value) {
    return value % 1000 == 0
        ? '${value ~/ 1000}'
        : (value / 1000).toStringAsFixed(1);
  }

  static String _formatBitrate(double value) => value.round().toString();
}

class AudioInfoSourceIdentity {
  const AudioInfoSourceIdentity({
    required this.songId,
    required this.path,
    required this.extension,
    required this.fileSize,
    required this.modifiedMicroseconds,
  });

  final int songId;
  final String path;
  final String extension;
  final int fileSize;
  final int modifiedMicroseconds;

  bool matches(FileStat stat) {
    return stat.type == FileSystemEntityType.file &&
        stat.size == fileSize &&
        stat.modified.microsecondsSinceEpoch == modifiedMicroseconds;
  }

  @override
  bool operator ==(Object other) {
    return other is AudioInfoSourceIdentity &&
        other.songId == songId &&
        other.path == path &&
        other.extension == extension &&
        other.fileSize == fileSize &&
        other.modifiedMicroseconds == modifiedMicroseconds;
  }

  @override
  int get hashCode =>
      Object.hash(songId, path, extension, fileSize, modifiedMicroseconds);
}

class AudioInfoRequest {
  const AudioInfoRequest({
    required this.identity,
    required this.disposition,
    required this.result,
  });

  final AudioInfoSourceIdentity identity;
  final AudioInfoRequestDisposition disposition;
  final Future<AudioInfoResult> result;
}

class AudioInfoCancellationToken {
  bool _isCancelled = false;

  bool get isCancelled => _isCancelled;

  void cancel() => _isCancelled = true;

  void check() {
    if (_isCancelled) throw const AudioInfoAnalysisCancelledException();
  }
}

class AudioInfoAnalysisCancelledException implements Exception {
  const AudioInfoAnalysisCancelledException();
}

class AudioInfoSourceChangedException implements Exception {
  const AudioInfoSourceChangedException();
}
