import 'package:flutter/material.dart';

/// カードの右下に置く小さなアイコンのボタン（目・虫メガネ・＋）
/// 押しやすいように、アイコンのまわり 12 ずつも押せる範囲にしている
class CardIconButton extends StatelessWidget {
  const CardIconButton({super.key, required this.icon, required this.color, required this.onTap});

  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  ///
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Icon(icon, size: 22, color: color),
      ),
    );
  }
}
