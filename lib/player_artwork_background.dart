import 'dart:typed_data';
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import 'artwork_image_cache.dart';

class PlayerArtworkBackground extends StatefulWidget {
  const PlayerArtworkBackground({
    super.key,
    required this.request,
    required this.generation,
    required this.blur,
    required this.brightness,
    this.screenBackdrop = false,
  });
  final ArtworkRequest request;
  final int generation;
  final double blur;
  final double brightness;
  final bool screenBackdrop;
  @override
  State<PlayerArtworkBackground> createState() =>
      _PlayerArtworkBackgroundState();
}

class _PlayerArtworkBackgroundState extends State<PlayerArtworkBackground> {
  Uint8List? _bytes;
  int _sequence = 0;
  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant PlayerArtworkBackground oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.request != widget.request ||
        oldWidget.generation != widget.generation) {
      _load();
    }
  }

  Future<void> _load() async {
    final sequence = ++_sequence;
    final bytes = await artworkImageCache.load(widget.request);
    if (!mounted || sequence != _sequence) return;
    setState(() => _bytes = bytes);
  }

  Color _shade(Color base) {
    final brightness = widget.brightness;
    if (brightness == 1) return base;
    final alpha = brightness < 1
        ? base.a + (1 - base.a) * (1 - brightness)
        : base.a * (2 - brightness);
    return base.withValues(alpha: alpha);
  }

  @override
  Widget build(BuildContext context) {
    final bytes = _bytes;
    return RepaintBoundary(
      child: ColoredBox(
        color: const Color(0xFF101014),
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 350),
          layoutBuilder: (current, previous) => Stack(
            fit: StackFit.expand,
            children: [...previous, if (current != null) current],
          ),
          child: bytes == null
              ? const SizedBox.expand(key: ValueKey('empty'))
              : Stack(
                  key: ObjectKey(bytes),
                  fit: StackFit.expand,
                  children: [
                    ClipRect(
                      child: ImageFiltered(
                        enabled: widget.blur > 0,
                        imageFilter: ImageFilter.blur(
                          sigmaX: widget.blur,
                          sigmaY: widget.blur,
                        ),
                        child: Image.memory(
                          bytes,
                          cacheWidth: 160,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => const SizedBox.expand(),
                        ),
                      ),
                    ),
                    DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          stops: widget.screenBackdrop
                              ? const [0, 0.57, 0.83, 1]
                              : const [0, 0.48, 1],
                          colors: widget.screenBackdrop
                              ? [
                                  _shade(const Color(0x40101014)),
                                  _shade(const Color(0xA6101014)),
                                  Color.lerp(
                                    _shade(const Color(0xE6101014)),
                                    const Color(0xE6101014),
                                    0.75,
                                  )!,
                                  const Color(0xFA101014),
                                ]
                              : [
                                  _shade(const Color(0x40101014)),
                                  _shade(const Color(0x80101014)),
                                  _shade(const Color(0xD9101014)),
                                ],
                        ),
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}
