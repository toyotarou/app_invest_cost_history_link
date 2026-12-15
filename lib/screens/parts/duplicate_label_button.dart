import 'package:flutter/material.dart';

/// 右の rel のカードの右上の「重複」ボタン（同じファンド名の組ごとに色が違う。押しているときはその色で塗る）
class DuplicateLabelButton extends StatelessWidget {
  const DuplicateLabelButton({super.key, required this.color, required this.selected, required this.onTap});

  final Color color;
  final bool selected;
  final VoidCallback onTap;

  ///
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Padding(
        // ラベルが小さいので、まわり 6 も押せる範囲にする
        padding: const EdgeInsets.all(6),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
          decoration: BoxDecoration(
            color: selected ? color.withValues(alpha: 0.3) : null,
            border: Border.all(color: color),
            borderRadius: BorderRadius.circular(3),
          ),
          child: Text('重複', style: TextStyle(fontSize: 11, color: color)),
        ),
      ),
    );
  }
}
