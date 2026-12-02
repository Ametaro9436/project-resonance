import 'dart:async';
import 'dart:collection';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:on_audio_query_pluse/on_audio_query.dart';

typedef ArtworkBytesLoader = Future<Uint8List?> Function(
  ArtworkRequest request,
);

int artworkRequestSizeForDisplay({
  required double logicalWidth,
  required double logicalHeight,
  required double devicePixelRatio,
}) {
  if (!logicalWidth.isFinite ||
      !logicalHeight.isFinite ||
      !devicePixelRatio.isFinite ||
      logicalWidth <= 0 ||
      logicalHeight <= 0 ||
      devicePixelRatio <= 0) {
    return 512;
  }

  final requiredPixels =
      math.max(logicalWidth, logicalHeight) * devicePixelRatio;
  if (requiredPixels <= 512) return 512;
  if (requiredPixels <= 640) return 640;
  return 768;
}

class ArtworkRequest {
  const ArtworkRequest({
    required this.id,
    required this.type,
    this.format = ArtworkFormat.JPEG,
    this.size = 200,
    this.quality = 50,
  });

  final int id;
  final ArtworkType type;
  final ArtworkFormat format;
  final int size;
  final int quality;

  @override
  bool operator ==(Object other) {
    return other is ArtworkRequest &&
        other.id == id &&
        other.type == type &&
        other.format == format &&
        other.size == size &&
        other.quality == quality;
  }

  @override
  int get hashCode => Object.hash(id, type, format, size, quality);
}

class ArtworkImageCache {
  ArtworkImageCache({
    required this.loader,
    this.maxEntries = 64,
    this.maxBytes = 8 * 1024 * 1024,
    this.requestTimeout = const Duration(seconds: 15),
  }) : assert(maxEntries > 0),
       assert(maxBytes > 0),
       assert(requestTimeout > Duration.zero);

  final ArtworkBytesLoader loader;
  final int maxEntries;
  final int maxBytes;
  final Duration requestTimeout;

  final LinkedHashMap<_ArtworkCacheKey, Uint8List> _entries =
      LinkedHashMap<_ArtworkCacheKey, Uint8List>();
  final Map<_ArtworkCacheKey, Future<Uint8List?>> _pending =
      <_ArtworkCacheKey, Future<Uint8List?>>{};

  int _generation = 0;
  int _cachedBytes = 0;
  int _requests = 0;
  int _cacheHits = 0;
  int _inFlightHits = 0;
  int _cacheMisses = 0;
  int _failures = 0;
  int _evictions = 0;
  int _invalidations = 0;
  int _widgetBuilds = 0;
  int _parentBuilds = 0;

  int get generation => _generation;

  Future<Uint8List?> load(ArtworkRequest request) {
    if (kDebugMode) _requests++;
    final key = _ArtworkCacheKey(request, _generation);
    final cached = _entries.remove(key);
    if (cached != null) {
      _entries[key] = cached;
      if (kDebugMode) _cacheHits++;
      return Future<Uint8List?>.value(cached);
    }

    final pending = _pending[key];
    if (pending != null) {
      if (kDebugMode) _inFlightHits++;
      return pending;
    }

    if (kDebugMode) _cacheMisses++;
    final future = Future<Uint8List?>.sync(() => loader(request))
        .timeout(requestTimeout)
        .then<Uint8List?>(
          (bytes) {
            if (bytes == null || bytes.isEmpty) {
              if (kDebugMode) _failures++;
              return null;
            }
            if (key.generation == _generation) _store(key, bytes);
            return bytes;
          },
          onError: (Object error, StackTrace stackTrace) {
            if (kDebugMode) _failures++;
            return null;
          },
        )
        .whenComplete(() {
          _pending.remove(key);
        });
    _pending[key] = future;
    return future;
  }

  void _store(_ArtworkCacheKey key, Uint8List bytes) {
    if (bytes.lengthInBytes > maxBytes) return;

    final previous = _entries.remove(key);
    if (previous != null) _cachedBytes -= previous.lengthInBytes;
    _entries[key] = bytes;
    _cachedBytes += bytes.lengthInBytes;

    while (_entries.length > maxEntries || _cachedBytes > maxBytes) {
      final oldestKey = _entries.keys.first;
      final oldest = _entries.remove(oldestKey)!;
      _cachedBytes -= oldest.lengthInBytes;
      if (kDebugMode) _evictions++;
    }
  }

  void invalidateAll() {
    _generation++;
    _entries.clear();
    _cachedBytes = 0;
    if (kDebugMode) _invalidations++;
  }

  void evict(ArtworkRequest request) {
    final key = _ArtworkCacheKey(request, _generation);
    final removed = _entries.remove(key);
    if (removed != null) _cachedBytes -= removed.lengthInBytes;
  }

  void recordWidgetBuild() {
    if (kDebugMode) _widgetBuilds++;
  }

  void recordParentBuild() {
    if (kDebugMode) _parentBuilds++;
  }

  Map<String, Object?> takeDiagnosticSnapshot() {
    final snapshot = <String, Object?>{
      'requests': _requests,
      'cacheHits': _cacheHits,
      'inFlightHits': _inFlightHits,
      'cacheMisses': _cacheMisses,
      'failures': _failures,
      'evictions': _evictions,
      'invalidations': _invalidations,
      'widgetBuilds': _widgetBuilds,
      'parentBuilds': _parentBuilds,
      'entries': _entries.length,
      'cachedBytes': _cachedBytes,
      'pendingRequests': _pending.length,
      'generation': _generation,
      'maxEntries': maxEntries,
      'maxBytes': maxBytes,
    };
    _requests = 0;
    _cacheHits = 0;
    _inFlightHits = 0;
    _cacheMisses = 0;
    _failures = 0;
    _evictions = 0;
    _invalidations = 0;
    _widgetBuilds = 0;
    _parentBuilds = 0;
    return snapshot;
  }
}

class _ArtworkCacheKey {
  const _ArtworkCacheKey(this.request, this.generation);

  final ArtworkRequest request;
  final int generation;

  @override
  bool operator ==(Object other) {
    return other is _ArtworkCacheKey &&
        other.request == request &&
        other.generation == generation;
  }

  @override
  int get hashCode => Object.hash(request, generation);
}

Future<Uint8List?> _queryArtwork(ArtworkRequest request) {
  return OnAudioQuery().queryArtwork(
    request.id,
    request.type,
    format: request.format,
    size: request.size,
    quality: request.quality,
  );
}

final ArtworkImageCache artworkImageCache = ArtworkImageCache(
  loader: _queryArtwork,
);

class CachedArtworkWidget extends StatefulWidget {
  const CachedArtworkWidget({
    super.key,
    required this.id,
    required this.type,
    this.cache,
    this.format = ArtworkFormat.JPEG,
    this.size = 200,
    this.quality = 50,
    this.artworkQuality = FilterQuality.low,
    this.artworkBorder,
    this.artworkWidth = 50,
    this.artworkHeight = 50,
    this.cacheWidth,
    this.cacheHeight,
    this.artworkFit = BoxFit.cover,
    this.artworkClipBehavior = Clip.antiAlias,
    this.artworkScale = 1.0,
    this.artworkRepeat = ImageRepeat.noRepeat,
    this.artworkColor,
    this.artworkBlendMode,
    this.keepOldArtwork = true,
    this.nullArtworkWidget,
    this.errorBuilder,
    this.frameBuilder,
  });

  final int id;
  final ArtworkType type;
  final ArtworkImageCache? cache;
  final ArtworkFormat format;
  final int size;
  final int quality;
  final FilterQuality artworkQuality;
  final BorderRadius? artworkBorder;
  final double artworkWidth;
  final double artworkHeight;
  final int? cacheWidth;
  final int? cacheHeight;
  final BoxFit artworkFit;
  final Clip artworkClipBehavior;
  final double artworkScale;
  final ImageRepeat artworkRepeat;
  final Color? artworkColor;
  final BlendMode? artworkBlendMode;
  final bool keepOldArtwork;
  final Widget? nullArtworkWidget;
  final ImageErrorWidgetBuilder? errorBuilder;
  final ImageFrameBuilder? frameBuilder;

  ArtworkRequest get request => ArtworkRequest(
    id: id,
    type: type,
    format: format,
    size: size,
    quality: quality,
  );

  @override
  State<CachedArtworkWidget> createState() => _CachedArtworkWidgetState();
}

class _CachedArtworkWidgetState extends State<CachedArtworkWidget> {
  late ArtworkImageCache _cache;
  late ArtworkRequest _request;
  late Future<Uint8List?> _future;
  Timer? _retryTimer;
  int _generation = 0;
  int _loadSequence = 0;

  @override
  void initState() {
    super.initState();
    _startLoad();
  }

  @override
  void didUpdateWidget(CachedArtworkWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    final nextCache = widget.cache ?? artworkImageCache;
    final nextRequest = widget.request;
    if (!identical(nextCache, _cache) ||
        nextRequest != _request ||
        nextCache.generation != _generation) {
      _startLoad();
    }
  }

  void _startLoad() {
    _retryTimer?.cancel();
    _cache = widget.cache ?? artworkImageCache;
    _request = widget.request;
    _generation = _cache.generation;
    final sequence = ++_loadSequence;
    _future = _load(sequence);
  }

  Future<Uint8List?> _load(int sequence) async {
    final bytes = await _cache.load(_request);
    if (bytes == null && mounted && sequence == _loadSequence) {
      _scheduleRetry(sequence);
    }
    return bytes;
  }

  void _scheduleRetry(int sequence) {
    _retryTimer?.cancel();
    _retryTimer = Timer(const Duration(seconds: 30), () {
      if (!mounted || sequence != _loadSequence) return;
      setState(_startLoad);
    });
  }

  Widget _placeholder() {
    return widget.nullArtworkWidget ??
        const Icon(Icons.image_not_supported, size: 50);
  }

  @override
  Widget build(BuildContext context) {
    _cache.recordWidgetBuild();
    return FutureBuilder<Uint8List?>(
      future: _future,
      builder: (context, snapshot) {
        final bytes = snapshot.data;
        if (bytes == null || bytes.isEmpty) return _placeholder();

        return ClipRRect(
          borderRadius: widget.artworkBorder ?? BorderRadius.circular(50),
          clipBehavior: widget.artworkClipBehavior,
          child: Image.memory(
            bytes,
            gaplessPlayback: widget.keepOldArtwork,
            repeat: widget.artworkRepeat,
            scale: widget.artworkScale,
            width: widget.artworkWidth,
            height: widget.artworkHeight,
            cacheWidth: widget.cacheWidth,
            cacheHeight: widget.cacheHeight,
            fit: widget.artworkFit,
            color: widget.artworkColor,
            colorBlendMode: widget.artworkBlendMode,
            filterQuality: widget.artworkQuality,
            frameBuilder: widget.frameBuilder,
            errorBuilder:
                widget.errorBuilder ??
                (context, error, stackTrace) => _placeholder(),
          ),
        );
      },
    );
  }

  @override
  void dispose() {
    _retryTimer?.cancel();
    super.dispose();
  }
}
