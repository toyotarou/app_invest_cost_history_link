import 'package:flutter/material.dart';

/// 左リストの青丸と右リストの赤丸を結ぶ線を描く
class LinkPainter extends CustomPainter {
  LinkPainter({
    required this.lineColor,
    required this.leftController,
    required this.rightController,
    required this.links,
    required this.leftWidth,
    required this.leftTop,
    required this.rightTop,
    required this.rightStart,
    required this.leftItemExtent,
    required this.rightItemExtent,
    required this.dotInset,
  }) : super(repaint: Listenable.merge(<Listenable?>[leftController, rightController]));

  /// 線の色
  final Color lineColor;

  final ScrollController leftController;
  final ScrollController rightController;
  final Map<int, int> links;
  final double leftWidth;

  /// 左リストの上端の位置（絞り込みボタンの高さ分だけ下がっている）
  final double leftTop;

  /// 右リストの上端の位置（「rel」「date」ボタンの高さ分だけ下がっている）
  final double rightTop;

  final double rightStart;
  final double leftItemExtent;
  final double rightItemExtent;
  final double dotInset;

  ///
  double _offset(ScrollController c) => c.hasClients ? c.offset : 0;

  ///
  Offset _blue(int i) =>
      Offset(leftWidth - dotInset, leftTop + i * leftItemExtent + leftItemExtent / 2 - _offset(leftController));

  ///
  Offset _red(int j) =>
      Offset(rightStart + dotInset, rightTop + j * rightItemExtent + rightItemExtent / 2 - _offset(rightController));

  @override
  void paint(Canvas canvas, Size size) {
    final Paint linkPaint = Paint()
      ..color = lineColor
      ..strokeWidth = 4
      ..style = PaintingStyle.stroke;

    links.forEach((int leftIndex, int rightIndex) {
      canvas.drawLine(_blue(leftIndex), _red(rightIndex), linkPaint);
    });
  }

  @override
  bool shouldRepaint(covariant LinkPainter oldDelegate) => true;
}
