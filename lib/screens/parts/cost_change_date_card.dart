import 'package:flutter/material.dart';

import '../../models/cost_change_date_model.dart';
import 'link_dot.dart';

/// 「date」の右リストのカード（取得総額が前の日から変わった日）
class CostChangeDateCard extends StatelessWidget {
  const CostChangeDateCard({
    super.key,
    required this.costChange,
    required this.count,
    required this.selected,
    required this.showLinkedColor,
    required this.linkedCardColor,
    required this.onTapRed,
    required this.showDot,
  });

  final CostChangeDateModel costChange;

  /// この日に紐付いている取引の数
  final int count;

  /// 赤丸で選んでいるか
  final bool selected;

  /// 紐付いているときに背景をうすい黄色にするか（年と月の両方を選んでいるときだけ true）
  final bool showLinkedColor;

  final Color linkedCardColor;

  final VoidCallback onTapRed;

  /// 赤丸を出すか（年と月の両方を選んでいるときだけ true。紐付けは年・月を決めてからしかしないため）
  /// 出さないときも、丸の場所はあけておく（中身の位置と、線の端の位置を変えないため）
  final bool showDot;

  ///
  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 8),
      decoration: BoxDecoration(
        // 紐付いている取引があるカードは、背景をうすい黄色にする
        color: selected
            ? const Color(0xFF4A1A1A)
            : ((showLinkedColor && count > 0) ? linkedCardColor : const Color(0xFF1E1E1E)),
        border: Border.all(color: selected ? Colors.red : Colors.white70, width: 2),
      ),
      child: Row(
        children: <Widget>[
          // margin 8 + border 2 + この4 + 左右のpadding 6 + 半径10 = 30（dotInset）
          const SizedBox(width: 4),
          Visibility(
            visible: showDot,
            maintainSize: true,
            maintainAnimation: true,
            maintainState: true,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onTapRed,
              child: const Padding(
                // 指で押しやすいように、触れる範囲を丸より大きくする
                padding: EdgeInsets.symmetric(horizontal: 6, vertical: 14),
                child: LinkDot(color: Color(0xFFE8352B)),
              ),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const SizedBox(height: 8),
                // 日付
                Text(costChange.date, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                // 取得総額の増減（lifetime の緑色の数字）
                Text(
                  '${(costChange.costDiff > 0) ? '+' : ''}${costChange.costDiff}円',
                  style: const TextStyle(fontSize: 10, color: Colors.greenAccent),
                ),
                // 紐付いている件数
                Text('$count件', style: const TextStyle(fontSize: 10, color: Colors.grey)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
