import 'package:flutter/material.dart';

import 'filter_button.dart';

/// 年（1段目）と月（2段目）の絞り込みボタン
class YearMonthFilter extends StatelessWidget {
  const YearMonthFilter({
    super.key,
    required this.selectedYear,
    required this.selectedMonth,
    required this.onTapYear,
    required this.onTapMonth,
  });

  final int? selectedYear;
  final int? selectedMonth;
  final void Function(int year) onTapYear;
  final void Function(int month) onTapMonth;

  ///
  @override
  Widget build(BuildContext context) {
    final int thisYear = DateTime.now().year;

    return Container(
      color: Theme.of(context).scaffoldBackgroundColor,
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Column(
        // 年の段はボタンが少なく真ん中に寄ってしまうので、左寄せにする
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          // ボタンを横長にすると画面の幅に収まらないので、横にスクロールできるようにする
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
            child: Row(
              children: <Widget>[
                // 2021年の取引は「777」で表示しないので、2022年から
                for (int year = 2022; year <= thisYear; year++)
                  FilterButton(label: year.toString(), selected: selectedYear == year, onTap: () => onTapYear(year)),
              ],
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
            child: Row(
              children: <Widget>[
                for (int month = 1; month <= 12; month++)
                  FilterButton(
                    label: month.toString().padLeft(2, '0'),
                    selected: selectedMonth == month,
                    onTap: () => onTapMonth(month),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
