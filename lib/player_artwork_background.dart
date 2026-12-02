import 'dart:typed_data';
import 'dart:ui' show ImageFilter;
import 'package:flutter/material.dart';
import 'artwork_image_cache.dart';

class PlayerArtworkBackground extends StatefulWidget {
  const PlayerArtworkBackground({required this.request, required this.generation});
  final ArtworkRequest request;
  final int generation;
  @override
  State<PlayerArtworkBackground> createState() => _PlayerArtworkBackgroundState();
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
    if (oldWidget.request != widget.request || oldWidget.generation != widget.generation) {
      _load();
    }
  }
  Future<void> _load() async {
    final sequence = ++_sequence;
    final bytes = await artworkImageCache.load(widget.request);
    if (!mounted || sequence != _sequence) return;
    setState(() => _bytes = bytes);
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
                    ClipRect(child: ImageFiltered(
                      imageFilter: ImageFilter.blur(sigmaX: 28, sigmaY: 28),
                      child: Image.memory(bytes, cacheWidth: 160, fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => const SizedBox.expand()),
                    )),
                    const DecoratedBox(decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter, end: Alignment.bottomCenter,
                        stops: [0, 0.48, 1],
                        colors: [Color(0x40101014), Color(0x80101014), Color(0xD9101014)],
                      ),
                    )),
                  ],
                ),
        ),
      ),
    );
  }
}

