import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';

class DownSwipeBack extends StatefulWidget {
  const DownSwipeBack({required this.child, required this.onBack, this.enabled = true, this.onHorizontal, this.lyricsMode = false});
  final bool lyricsMode;
  final Widget child;
  final VoidCallback onBack;
  final bool enabled;
  final ValueChanged<bool>? onHorizontal;
  @override
  State<DownSwipeBack> createState() => _DownSwipeBackState();
}

class _DownSwipeBackState extends State<DownSwipeBack> {
  double _offset = 0;
  double _overscroll = 0;
  bool _settling = false;
  bool _scrollDrag = false;
  int? _lyricsPointer;
  Offset? _lyricsStart;
  bool _lyricsTracking = false;

  void _lyricsDown(PointerDownEvent event, double height) {
    if (!widget.lyricsMode || _settling || _lyricsPointer != null) return;
    if (event.localPosition.dy < height * 0.25 || event.localPosition.dy > height * 0.70) return;
    _lyricsPointer = event.pointer;
    _lyricsStart = event.position;
    _lyricsTracking = false;
  }

  void _lyricsMove(PointerMoveEvent event) {
    if (event.pointer != _lyricsPointer || _lyricsStart == null || _settling) return;
    final delta = event.position - _lyricsStart!;
    if (!_lyricsTracking && delta.dy >= 110 && delta.dy > delta.dx.abs() * 1.8) _lyricsTracking = true;
    if (_lyricsTracking) setState(() => _offset = max(0.0, delta.dy - 110));
  }

  void _lyricsEnd(PointerEvent event, {bool cancelled = false}) {
    if (event.pointer != _lyricsPointer) return;
    final delta = event.position - _lyricsStart!;
    final tracking = _lyricsTracking;
    _lyricsPointer = null;
    _lyricsStart = null;
    _lyricsTracking = false;
    if (tracking) unawaited(_finish(!cancelled && delta.dy >= 180 && delta.dy > delta.dx.abs() * 1.8));
  }

  Future<void> _finish(bool close) async {
    if (_settling || !mounted) return;
    setState(() {
      _settling = true;
      _offset = close ? MediaQuery.sizeOf(context).height : 0;
      _overscroll = 0;
      _scrollDrag = false;
    });
    await Future<void>.delayed(const Duration(milliseconds: 220));
    if (!mounted) return;
    if (close && widget.enabled) widget.onBack();
    if (mounted) setState(() { _offset = 0; _settling = false; });
  }

  bool _onScroll(ScrollNotification n) {
    if (!widget.enabled || _settling || _lyricsPointer != null || n.depth != 0 || n.metrics.axis != Axis.vertical) return false;
    if (n is ScrollStartNotification && n.dragDetails != null) {
      _overscroll = 0;
      _scrollDrag = true;
    }
    if (n is OverscrollNotification && n.dragDetails != null && _scrollDrag && n.metrics.extentBefore <= 0.5 && n.overscroll < 0) {
      _overscroll += -n.overscroll;
      setState(() => _offset = _overscroll * 0.65);
    }
    if (n is ScrollUpdateNotification && n.dragDetails != null && (n.scrollDelta ?? 0) > 0 && _overscroll > 0) {
      _overscroll = 0;
      setState(() => _offset = 0);
    }
    if (n is ScrollEndNotification && _scrollDrag) {
      _scrollDrag = false;
      if (_overscroll > 0) unawaited(_finish(_overscroll >= 110));
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled) return widget.child;
    return LayoutBuilder(builder: (context, constraints) => Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (event) => _lyricsDown(event, constraints.maxHeight),
      onPointerMove: _lyricsMove,
      onPointerUp: _lyricsEnd,
      onPointerCancel: (event) => _lyricsEnd(event, cancelled: true),
      child: ClipRect(child: NotificationListener<ScrollNotification>(
      onNotification: _onScroll,
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onVerticalDragUpdate: (d) {
          if (!_settling && _lyricsPointer == null) setState(() => _offset = max(0.0, _offset + d.delta.dy));
        },
        onVerticalDragEnd: (d) { if (_lyricsPointer == null && !_settling && _offset > 0) unawaited(_finish(_offset >= 100 || (_offset >= 30 && (d.primaryVelocity ?? 0) >= 600))); },
        onVerticalDragCancel: () { if (_lyricsPointer == null && _offset > 0) unawaited(_finish(false)); },
        onHorizontalDragEnd: widget.onHorizontal == null ? null : (d) {
          final v = d.primaryVelocity ?? 0;
          if (v.abs() >= 250) widget.onHorizontal!(v < 0);
        },
        child: AnimatedContainer(
          duration: _settling ? const Duration(milliseconds: 220) : Duration.zero,
          curve: Curves.easeOutCubic,
          transform: Matrix4.translationValues(0, _offset, 0),
          child: widget.child,
        ),
      ),
    ))));
  }
}
