import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

class PlayerGlassSurface extends StatelessWidget {
  const PlayerGlassSurface({
    super.key,
    required this.enabled,
    required this.tint,
    required this.child,
    this.shape = const StadiumBorder(),
    this.inset = EdgeInsets.zero,
  });

  final bool enabled;
  final Color tint;
  final Widget child;
  final OutlinedBorder shape;
  final EdgeInsets inset;

  static final _blur = ImageFilter.blur(sigmaX: 5, sigmaY: 5);

  @override
  Widget build(BuildContext context) {
    if (!enabled) return child;
    return Stack(
      fit: StackFit.passthrough,
      children: [
        Positioned.fill(
          child: IgnorePointer(
            child: Padding(
              padding: inset,
              child: ClipPath(
                clipper: ShapeBorderClipper(shape: shape),
                child: BackdropFilter(
                  filter: _blur,
                  child: DecoratedBox(
                    decoration: ShapeDecoration(
                      color: tint,
                      shape: shape.copyWith(
                        side: const BorderSide(color: Color(0x55E7DAFF)),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        child,
      ],
    );
  }
}
