import 'package:flutter/material.dart';

/// 左リストの青丸・右リストの赤丸
class LinkDot extends StatelessWidget {
  const LinkDot({
    super.key,
    required this.color,
    this.borderColor = const Color(0xFF1B2A38),
    this.borderWidth = 2,
    this.radius = 10,
  });

  final Color color;
  final Color borderColor;
  final double borderWidth;

  /// 丸の半径（線の位置の計算 dotInset は、この 10 を前提にしている）
  final double radius;

  ///
  @override
  Widget build(BuildContext context) {
    return Container(
      width: radius * 2,
      height: radius * 2,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color,
        border: Border.all(color: borderColor, width: borderWidth),
      ),
    );
  }
}
