import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:on_audio_query_pluse/on_audio_query.dart';
import 'package:path_provider/path_provider.dart';

import 'artwork_image_cache.dart';

/// Only the active track requests artwork. Rapid skips replace pending work.
class NotificationArtwork {
  NotificationArtwork({
    ArtworkImageCache? images,
    Future<Directory> Function()? cacheDirectory,
    this.maxEntries = 16,
  }) : assert(maxEntries > 0),
       _images = images ?? artworkImageCache,
       _cacheDirectory = cacheDirectory ?? getTemporaryDirectory;

  static const _size = 256;
  static const _maxFileBytes = 512 * 1024;
  final ArtworkImageCache _images;
  final Future<Directory> Function() _cacheDirectory;
  final int maxEntries;
  final _files = <String, File>{};
  Future<Directory>? _directory;
  ({String id, void Function(Uri?) publish})? _pending;
  bool _running = false;
  int _sequence = 0;
  int? _generation;
  final _filePrefix = DateTime.now().microsecondsSinceEpoch;
  int _fileSequence = 0;
  int _cacheRevision = 0;

  int get cacheRevision => _cacheRevision;

  Uri? uriFor(String id) =>
      _generation == _images.generation ? _files[id]?.uri : null;

  void select(String? id, void Function(Uri?) publish) {
    _sequence++;
    _pending = id == null ? null : (id: id, publish: publish);
    if (!_running && _pending != null) unawaited(_drain());
  }

  Future<void> _drain() async {
    _running = true;
    try {
      while (_pending != null) {
        final request = _pending!;
        _pending = null;
        final sequence = _sequence;
        Uri? uri;
        try {
          uri = await _load(request.id, sequence);
        } catch (_) {
          // Artwork failure must not affect transport or playback state.
        }
        if (sequence == _sequence) request.publish(uri);
      }
    } finally {
      _running = false;
    }
  }

  Future<Uri?> _load(String id, int sequence) async {
    final songId = int.tryParse(id);
    if (songId == null) return null;
    final generation = _images.generation;
    if (_generation != generation) {
      for (final key in _files.keys.toList()) {
        await _remove(key);
      }
      _generation = generation;
    }
    final cached = _files[id];
    if (cached != null) {
      if (await cached.exists()) {
        _files.remove(id);
        _files[id] = cached;
        return generation == _images.generation ? cached.uri : null;
      }
      _files.remove(id);
      _cacheRevision++;
    }

    final bytes = await _images
        .load(
          ArtworkRequest(
            id: songId,
            type: ArtworkType.AUDIO,
            size: _size,
            quality: 80,
          ),
        )
        .timeout(const Duration(seconds: 3), onTimeout: () => null);
    if (bytes == null ||
        sequence != _sequence ||
        generation != _images.generation) {
      return null;
    }

    // Older Android artwork providers can ignore the requested dimensions.
    final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
    try {
      final descriptor = await ui.ImageDescriptor.encoded(buffer);
      try {
        final longest = math.max(descriptor.width, descriptor.height);
        var output = bytes;
        var extension = 'jpg';
        if (longest > _size) {
          final codec = await descriptor.instantiateCodec(
            targetWidth: math.max(
              1,
              (descriptor.width * _size / longest).round(),
            ),
            targetHeight: math.max(
              1,
              (descriptor.height * _size / longest).round(),
            ),
          );
          try {
            final frame = await codec.getNextFrame();
            try {
              final resized = await frame.image.toByteData(
                format: ui.ImageByteFormat.png,
              );
              if (resized == null) return null;
              output = resized.buffer.asUint8List(
                resized.offsetInBytes,
                resized.lengthInBytes,
              );
              extension = 'png';
            } finally {
              frame.image.dispose();
            }
          } finally {
            codec.dispose();
          }
        }
        if (output.length > _maxFileBytes ||
            sequence != _sequence ||
            generation != _images.generation) {
          return null;
        }
        final directory = await (_directory ??= _openDirectory());
        if (sequence != _sequence || generation != _images.generation) {
          return null;
        }
        while (_files.length >= maxEntries) {
          await _remove(_files.keys.first);
        }
        final file = File(
          '${directory.path}/${_filePrefix}_${_fileSequence++}.$extension',
        );
        try {
          await file.writeAsBytes(output);
        } catch (_) {
          if (await file.exists()) await file.delete();
          rethrow;
        }
        _files[id] = file;
        _cacheRevision++;
        return generation == _images.generation ? file.uri : null;
      } finally {
        descriptor.dispose();
      }
    } finally {
      buffer.dispose();
    }
  }

  Future<void> _remove(String id) async {
    final file = _files[id]!;
    if (await file.exists()) await file.delete();
    _files.remove(id);
    _cacheRevision++;
  }

  Future<Directory> _openDirectory() async {
    final cache = await _cacheDirectory();
    final directory = Directory('${cache.path}/notification-artwork');
    if (await directory.exists()) await directory.delete(recursive: true);
    return directory.create(recursive: true);
  }
}
