import 'package:flutter/material.dart';

/// 絞り込み用の細長いボタン（押している間は少し縮んで色が変わり、選ばれている間は色が付く）
class FilterButton extends StatefulWidget {
  const FilterButton({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.width = 64,
    this.height = 28,
    this.color,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  /// ボタンの幅と高さ（年・月・rel・date のボタンは 64 × 28）
  final double width;
  final double height;

  /// ボタンの基調の色（指定したときは、枠と選ばれたときの背景がこの色になる）
  final Color? color;

  @override
  State<FilterButton> createState() => FilterButtonState();
}

class FilterButtonState extends State<FilterButton> {
  bool pressed = false;

  ///
  @override
  Widget build(BuildContext context) {
    // lifetime の assets_cost_day_list_display_alert.dart の年・月のボタン（_displaySelectChip）と同じ配色
    Color bgColor = Colors.transparent;
    if (pressed) {
      bgColor = Colors.white.withValues(alpha: 0.2);
    }
    if (widget.selected) {
      bgColor = (widget.color ?? Colors.yellowAccent).withValues(alpha: 0.3);
    }

    final Color borderColor = (widget.color ?? Colors.white).withValues(alpha: (widget.color == null) ? 0.5 : 0.8);
    // 文字は、どのボタンも白
    // final Color textColor = widget.color ?? Colors.white;
    const Color textColor = Colors.white;

    return GestureDetector(
      onTapDown: (_) => setState(() => pressed = true),
      onTapUp: (_) => setState(() => pressed = false),
      onTapCancel: () => setState(() => pressed = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: pressed ? 0.9 : 1,
        duration: const Duration(milliseconds: 80),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 80),
          width: widget.width,
          height: widget.height,
          // 押し間違えないように、ボタンどうしの間をあける
          margin: const EdgeInsets.symmetric(horizontal: 5),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: bgColor,
            border: Border.all(color: borderColor),
            borderRadius: BorderRadius.circular(5),
          ),
          child: Text(widget.label, style: const TextStyle(fontSize: 12, color: textColor)),
        ),
      ),
    );
  }
}
