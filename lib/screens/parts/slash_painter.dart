import 'package:flutter/material.dart';

/// 右上から左下に、斜めの線を1本引く（しばらく買っていない rel のカードに×の代わりに引く）
class SlashPainter extends CustomPainter {
  const SlashPainter({required this.color, this.strokeWidth = 3});

  final Color color;
  final double strokeWidth;

  ///
  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawLine(Offset(size.width, 0), Offset(0, size.height), paint);
  }

  ///
  @override
  bool shouldRepaint(covariant SlashPainter oldDelegate) {
    return oldDelegate.color != color || oldDelegate.strokeWidth != strokeWidth;
  }
}
