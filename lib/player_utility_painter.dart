import 'package:flutter/material.dart';

class PlayerUtilityPainter extends CustomPainter {
  const PlayerUtilityPainter({required this.shuffle, required this.color});
  final bool shuffle;
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 24, size.height / 24);
    final p = Paint()..color = color..style = PaintingStyle.stroke
      ..strokeWidth = 1.65..strokeCap = StrokeCap.round..strokeJoin = StrokeJoin.round;
    final path = Path();
    if (shuffle) {
      path.moveTo(2, 6); path.lineTo(5, 6);
      path.cubicTo(11, 6, 13, 18, 19, 18); path.lineTo(22, 18);
      path.moveTo(18, 14); path.lineTo(22, 18); path.lineTo(18, 22);
      path.moveTo(2, 18); path.lineTo(5, 18);
      path.cubicTo(7, 18, 8.5, 16.5, 10, 14.5);
      path.moveTo(14, 9.5); path.cubicTo(15.5, 7.5, 17, 6, 19, 6);
      path.lineTo(22, 6);
      path.moveTo(18, 2); path.lineTo(22, 6); path.lineTo(18, 10);
    } else {
      path.moveTo(12, 2.5);
      path.cubicTo(0, 3, -1, 20, 12, 22);
      path.cubicTo(17, 22.5, 21, 19, 22, 15);
      path.cubicTo(13, 18, 7, 10, 12, 2.5); path.close();
      path.moveTo(19, 2); path.lineTo(19, 10);
      path.moveTo(15, 6); path.lineTo(23, 6);
    }
    canvas.drawPath(path, p);
    canvas.restore();
  }
  @override
  bool shouldRepaint(covariant PlayerUtilityPainter oldDelegate) =>
      oldDelegate.shuffle != shuffle || oldDelegate.color != color;
}

