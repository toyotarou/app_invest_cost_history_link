import 'package:flutter/material.dart';

import '../../const/accumulation_schedule_data.dart';
import '../../extensions/extensions.dart';
import '../../models/accumulation_schedule_model.dart';
import '../../models/relational_id_model.dart';
import '../../models/toushi_shintaku_history_model.dart';
import '../../models/toushi_shintaku_model.dart';
import '../parts/invest_dialog.dart';
import 'rel_suuryou_line_chart_alert.dart';

/// rel のカードのリストアイコンを押したときのダイアログの中身
/// その rel に紐付いている取引のうち、押したカードと注文金額・支払方法が同じもの（購入履歴）を、注文日の古い順に年ごとに区切って出す
class RelPurchaseHistoryAlert extends StatelessWidget {
  // const RelPurchaseHistoryAlert({super.key, required this.rel, required this.itemList, required this.dateLinkMap});
  const RelPurchaseHistoryAlert({
    super.key,
    required this.rel,
    required this.itemList,
    required this.dateLinkMap,
    required this.holdingList,
    required this.recordStartDate,
    required this.hasSpotPurchase,
    required this.spotItemList,
    required this.monthlyItemList,
  });

  /// 押した rel のカードのデータ
  final RelationalIdModel rel;

  /// その rel に紐付いている取引
  final List<ToushiShintakuHistoryModel> itemList;

  /// 取引 → 「date」で紐付いている日付
  final Map<ToushiShintakuHistoryModel, String> dateLinkMap;

  /// この rel の保有データ（t_toushi_shintaku_datas。日ごとの取得総額・評価額）
  /// 保有データは rel ごと（支払方法・金額で分かれていない）なので、同じ rel のカードはどれも同じ中身になる
  final List<ToushiShintakuModel> holdingList;

  /// 保有データ全体の、いちばん古い日（記録を始めた日。2022-01-01 のはず）
  /// この rel の保有データがこの日から始まっていれば、2022年より前から買っていたことになる
  final String recordStartDate;

  /// この rel にスポット購入があるか（保有データの取得総額・評価額には、スポット購入の分も入っている）
  final bool hasSpotPurchase;

  /// この rel のスポット購入の取引（成績からスポット購入の口数・金額を抜くために使う）
  final List<ToushiShintakuHistoryModel> spotItemList;

  /// この rel の積立（積立購入・再投資）の取引全部（カードの支払方法・金額で分けない。件数と1回目の日を出すために使う）
  final List<ToushiShintakuHistoryModel> monthlyItemList;

  /// 金額の文字色（左右のカードと同じピンク）
  static const Color amountColor = Color(0xFFFBB6CE);

  /// 支払方法の文字色（左右のカードと同じライトグリーン）
  static const Color payMethodColor = Colors.lightGreen;

  /// 口座区分の文字色（左右のカードと同じライトブルー）
  static const Color accountKindColor = Colors.lightBlue;

  ///
  @override
  Widget build(BuildContext context) {
    // 注文日の古い順（同じ日なら id の小さい順）
    // 前は新しい順にしていた
    // final List<ToushiShintakuHistoryModel> sortedList = <ToushiShintakuHistoryModel>[...itemList]
    //   ..sort((ToushiShintakuHistoryModel a, ToushiShintakuHistoryModel b) {
    //     final int compare = b.orderDate.compareTo(a.orderDate);
    //     return (compare != 0) ? compare : b.id.compareTo(a.id);
    //   });
    // 「date」が 777 の取引は出さない
    // 押したカードと注文金額・支払方法が同じ取引だけを出す（楽天キャッシュと楽天ペイ残高は同じとみなす）
    final List<ToushiShintakuHistoryModel> sortedList =
        itemList
            .where(
              (ToushiShintakuHistoryModel item) =>
                  dateLinkMap[item] != '777' &&
                  item.orderPrice == rel.orderPrice &&
                  _normalizePayMethod(item.payMethod) == _normalizePayMethod(rel.payMethod),
            )
            .toList()
          ..sort((ToushiShintakuHistoryModel a, ToushiShintakuHistoryModel b) {
            final int compare = a.orderDate.compareTo(b.orderDate);
            return (compare != 0) ? compare : a.id.compareTo(b.id);
          });

    // 全部の受渡金額の合計（上の段に出していたが、いらなくなった）
    // final int totalPayPrice = sortedList.fold(0, (int sum, ToushiShintakuHistoryModel item) => sum + item.payPrice);

    // 年ごとの件数と受渡金額の合計（年の見出しに出す）
    final Map<String, int> yearCountMap = <String, int>{};
    final Map<String, int> yearTotalMap = <String, int>{};
    for (final ToushiShintakuHistoryModel item in sortedList) {
      final String year = (item.orderDate.length >= 4) ? item.orderDate.substring(0, 4) : '';
      yearCountMap[year] = (yearCountMap[year] ?? 0) + 1;
      yearTotalMap[year] = (yearTotalMap[year] ?? 0) + item.payPrice;
    }

    // // 支払方法と注文金額の組ごとの件数（上の段に出す。1つの rel の中に、支払方法の違う積立がいくつか入っていることがあるため）
    // // 出す順は、その組を最初に買った日の古い順（sortedList が古い順なので、先に出てきた順）
    // final Map<String, int> payMethodCountMap = <String, int>{};
    // for (final ToushiShintakuHistoryModel item in sortedList) {
    //   final String key = '${(item.payMethod == '') ? '支払方法なし' : item.payMethod}|${item.orderPrice}';
    //   payMethodCountMap[key] = (payMethodCountMap[key] ?? 0) + 1;
    // }

    // 年の見出しと取引を、上から出す順に並べる
    final List<Widget> rowList = <Widget>[];
    String currentYear = '';
    for (final ToushiShintakuHistoryModel item in sortedList) {
      final String year = (item.orderDate.length >= 4) ? item.orderDate.substring(0, 4) : '';
      if (year != currentYear) {
        currentYear = year;
        rowList.add(_yearHeader(year: year, count: yearCountMap[year] ?? 0, total: yearTotalMap[year] ?? 0));
      }

      rowList.add(_itemRow(item: item));
    }

    // 前は、ダイアログ全体に半透明の黒の下敷きを敷いていた（太い白線の下の一覧だけに敷く形に変えた）
    // return ClipRRect(
    //   borderRadius: BorderRadius.circular(30),
    //   child: Scaffold(
    //   backgroundColor: Colors.black.withValues(alpha: 0.8),
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: DefaultTextStyle(
          style: const TextStyle(color: Colors.white),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                // 太い白線の上（タイトル・ファンド名・口座区分・合計）も、下の一覧と同じ角丸の半透明の黒の下敷きで囲む
                Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.75),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: <Widget>[Text('購入履歴　rel ${rel.relationalId}'), Text('${sortedList.length}件')],
                      ),
                      const SizedBox(height: 6),
                      Text(rel.fundName, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                      // 積立設定（accumulation_schedule_data.dart）の積立指定日。積立設定が無い（終わった）ものは出さない
                      if (_scheduledDay() != null)
                        Text('毎月${_scheduledDay()}日', style: const TextStyle(fontSize: 12, color: Colors.white)),
                      Text(rel.accountKind, style: const TextStyle(fontSize: 12, color: accountKindColor)),
                      const SizedBox(height: 4),
                      // 前は、支払方法と注文金額の組ごとに件数を出していた（押したカードの組だけを出すことにした）
                      // // 支払方法（注文金額・件数）。組ごとに1行
                      // ...payMethodCountMap.entries.map((MapEntry<String, int> e) {
                      //   final List<String> parts = e.key.split('|');
                      //   return Row(
                      //     children: <Widget>[
                      //       Expanded(
                      //         child: Text(
                      //           parts[0],
                      //           style: const TextStyle(fontSize: 12, color: payMethodColor),
                      //           overflow: TextOverflow.ellipsis,
                      //         ),
                      //       ),
                      //       Text(
                      //         '${parts[1].toInt().toCurrency()}円',
                      //         style: const TextStyle(fontSize: 12, color: amountColor),
                      //       ),
                      //       SizedBox(
                      //         width: 44,
                      //         child: Text('${e.value}件', textAlign: TextAlign.right, style: const TextStyle(fontSize: 12)),
                      //       ),
                      //     ],
                      //   );
                      // }),
                      // 押したカードの支払方法と注文金額
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: Text(
                              rel.payMethod,
                              style: const TextStyle(fontSize: 12, color: payMethodColor),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Text(
                            '${rel.orderPrice.toCurrency()}円',
                            style: const TextStyle(fontSize: 12, color: amountColor),
                          ),
                          // グラフのアイコン：押すと、積立購入の口数の折れ線グラフをダイアログで出す
                          GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () => InvestDialog(
                              context: context,
                              widget: RelSuuryouLineChartAlert(rel: rel, itemList: sortedList),
                            ),
                            child: const Padding(
                              padding: EdgeInsets.only(left: 10),
                              // child: Icon(Icons.currency_yen, size: 20, color: Colors.yellowAccent),
                              child: Icon(Icons.stacked_line_chart, size: 20, color: Colors.yellowAccent),
                            ),
                          ),
                        ],
                      ),
                      // 保有データの開始日と終了日（日付・評価額）、2022年より前から買っていたときは「それ以前」
                      ..._holdingRowList(),
                      // 合計金額はいらなくなった
                      // Align(
                      //   alignment: Alignment.centerRight,
                      //   child: Text(
                      //     '合計 ${totalPayPrice.toCurrency()}円',
                      //     style: const TextStyle(fontSize: 13, color: amountColor),
                      //   ),
                      // ),
                    ],
                  ),
                ),
                Divider(color: Colors.white.withValues(alpha: 0.4), thickness: 5),
                // 太い白線の下の一覧は、後ろの画面が透けて見にくいので、角丸の半透明の黒の下敷きで囲む
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.75),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    clipBehavior: Clip.antiAlias,
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: sortedList.isEmpty
                        ? const Center(
                            child: Text('購入履歴がありません', style: TextStyle(color: Colors.grey)),
                          )
                        : ListView(children: rowList),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// 保有データの「開始」「終了」「それ以前」の行（表示のしかたは、あとで変える予定）
  List<Widget> _holdingRowList() {
    if (holdingList.isEmpty) {
      return <Widget>[];
    }

    // 日付（yyyy-MM-dd）の古い順に並べる
    final List<ToushiShintakuModel> sortedHoldingList = <ToushiShintakuModel>[...holdingList]
      ..sort((ToushiShintakuModel a, ToushiShintakuModel b) => _holdingDate(a).compareTo(_holdingDate(b)));

    final ToushiShintakuModel first = sortedHoldingList.first;
    final ToushiShintakuModel last = sortedHoldingList.last;

    // 開始日・終了日の行を出さなくなったので、今は使っていない
    // const TextStyle labelStyle = TextStyle(fontSize: 12, color: Colors.grey);

    final List<Widget> rowList = <Widget>[
      const SizedBox(height: 8),
      // Text('開始：${_holdingDate(first)}　評価額 ${_yen(first.jikaHyoukagaku)}', style: labelStyle),
      // Text('終了：${_holdingDate(last)}　評価額 ${_yen(last.jikaHyoukagaku)}', style: labelStyle),
      // 見出しは付けず、「日付　取得総額　評価額」を列をそろえて並べる（上が開始日、下が終了日）
      // Text(
      //   '開始：${_holdingDate(first)}　取得総額 ${_yen(first.shutokuSougaku)}　評価額 ${_yen(first.jikaHyoukagaku)}',
      //   style: labelStyle,
      // ),
      // Text(
      //   '終了：${_holdingDate(last)}　取得総額 ${_yen(last.shutokuSougaku)}　評価額 ${_yen(last.jikaHyoukagaku)}',
      //   style: labelStyle,
      // ),
      // 開始日・終了日の行は、下の「期間・積立の件数と口数・払った額 → 今の評価額」にまとめた
      // （開始日の行が、スポット購入の日になってしまうことがあり、分かりにくかった）
      // _holdingRow(model: first, style: labelStyle),
      // _holdingRow(model: last, style: labelStyle),
    ];

    // 「それ以前」の行はいらなくなった
    // // 保有データが記録の始まりの日からあるときは、2022年より前から買っていた
    // // その日の取得総額が、2022年より前に買った分になる
    // if (_holdingDate(first) == recordStartDate) {
    //   // 開始・終了の行と同じ列の並びで、日付の代わりに「それ以前」と出す（オレンジ）
    //   // rowList.add(
    //   //   Text(
    //   //     'それ以前：取得総額 ${_yen(first.shutokuSougaku)}　評価額 ${_yen(first.jikaHyoukagaku)}（${_holdingDate(first)} 時点）',
    //   //     style: const TextStyle(fontSize: 12, color: Colors.orangeAccent),
    //   //   ),
    //   // );
    //   rowList.add(
    //     _holdingRow(
    //       model: first,
    //       style: const TextStyle(fontSize: 12, color: Colors.orangeAccent),
    //       dateLabel: 'それ以前',
    //     ),
    //   );
    // }

    // 前の計算：開始日の値を引くやり方（スポット購入の分と、2022年より前の分の値上がりが混ざっていた）
    // // 開始から終了までに増えた評価額 ÷ 増えた取得総額（＝その間に入れたお金が、いくらになったか）
    // // 例：(403,910 - 47,602) / (363,354 - 50,208) = 1.1378　→　113.78%
    // // 引く「開始」の値は、記録を始めた日（2022-01-01）より前から持っていたときだけ、開始日の値を使う
    // // 記録の途中で買い始めたときは、開始日の値は「1回目に買った分」なので、引くと1回目が抜けてしまう。そのときは 0 から数える
    // // final int? startCost = _number(first.shutokuSougaku);
    // // final int? startValue = _number(first.jikaHyoukagaku);
    // final bool heldBeforeRecord = _holdingDate(first) == recordStartDate;
    // final int? startCost = heldBeforeRecord ? _number(first.shutokuSougaku) : 0;
    // final int? endCost = _number(last.shutokuSougaku);
    // final int? startValue = heldBeforeRecord ? _number(first.jikaHyoukagaku) : 0;
    // final int? endValue = _number(last.jikaHyoukagaku);

    // if (startCost != null && endCost != null && startValue != null && endValue != null && endCost != startCost) {
    //   final double ratio = (endValue - startValue) / (endCost - startCost);

    //   rowList.add(const SizedBox(height: 4));
    //   rowList.add(
    //     Text(
    //       '(${endValue.toCurrency()} - ${startValue.toCurrency()}) / (${endCost.toCurrency()} - ${startCost.toCurrency()}) = ${ratio.toStringAsFixed(4)}',
    //       style: const TextStyle(fontSize: 11, color: Colors.orangeAccent),
    //     ),
    //   );
    //   rowList.add(
    //     Align(
    //       alignment: Alignment.centerRight,
    //       child: Text(
    //         '${(ratio * 100).toStringAsFixed(2)}%',
    //         style: const TextStyle(fontSize: 14, color: Colors.orangeAccent, fontWeight: FontWeight.bold),
    //       ),
    //     ),
    //   );

    //   // パーセントの下に、増えた評価額 - 増えた取得総額（＝儲け／損失の金額）を出す
    //   final int profit = (endValue - startValue) - (endCost - startCost);
    //   rowList.add(
    //     Align(
    //       alignment: Alignment.centerRight,
    //       child: Text(
    //         '（${profit.abs().toCurrency()}円 ${(profit >= 0) ? '儲け' : '損失'}）',
    //         style: TextStyle(fontSize: 12, color: (profit >= 0) ? Colors.orangeAccent : Colors.redAccent),
    //       ),
    //     ),
    //   );

    //   // スポット購入があるときは、その下に水色で「スポット購入あり」と出す（上の成績にはスポット購入の分も入っているため）
    //   if (hasSpotPurchase) {
    //     rowList.add(
    //       const Align(
    //         alignment: Alignment.centerRight,
    //         child: Text('スポット購入あり', style: TextStyle(fontSize: 12, color: Colors.lightBlueAccent)),
    //       ),
    //     );
    //   }
    // }

    // 毎月の積立だけの成績（スポット購入の分と、記録を始める前（2022年より前）から持っていた分を、口数で抜く）
    //   積立の取得総額 ＝ 終了日の取得総額 － スポット購入で払った金額 －（2022年より前の分の取得総額）
    //   積立の口数　　 ＝ 終了日の保有口数 － スポット購入で買った口数 －（2022年より前の分の口数）
    //   積立の評価額　 ＝ 終了日の評価額 × 積立の口数 ÷ 終了日の保有口数（同じファンドなので、1口の値段は同じ）
    //   倍率 ＝ 積立の評価額 ÷ 積立の取得総額
    final bool heldBeforeRecord = _holdingDate(first) == recordStartDate;

    final int? endCost = _number(last.shutokuSougaku);
    final int? endValue = _number(last.jikaHyoukagaku);
    final int endUnits = last.hoyuuSuuryou;

    // 記録を始める前から持っていた分（記録を始めた日の取得総額・口数）
    final int preCost = heldBeforeRecord ? (_number(first.shutokuSougaku) ?? 0) : 0;
    final int preUnits = heldBeforeRecord ? first.hoyuuSuuryou : 0;

    // スポット購入の分（終了日までに反映されたもの）
    int spotCost = 0;
    int spotUnits = 0;
    for (final ToushiShintakuHistoryModel spot in spotItemList) {
      if (spot.costChangeDate == '' || spot.costChangeDate.compareTo(_holdingDate(last)) <= 0) {
        spotCost += spot.payPrice;
        spotUnits += spot.suuryou;
      }
    }

    if (endCost != null && endValue != null && endUnits > 0) {
      final int monthlyCost = endCost - spotCost - preCost;
      final int monthlyUnits = endUnits - spotUnits - preUnits;

      if (monthlyCost > 0 && monthlyUnits > 0) {
        final int monthlyValue = (endValue * monthlyUnits / endUnits).round();
        final double ratio = monthlyValue / monthlyCost;

        // 前の見せ方：「評価額 × 口数 / 口数 = 積立の評価額」「積立の評価額 / 積立の取得総額 = 倍率」の式（分かりにくかった）
        // rowList.add(const SizedBox(height: 4));

        // const TextStyle formulaStyle = TextStyle(fontSize: 11, color: Colors.orangeAccent);

        // // スポット購入か、2022年より前の分があるときは、まず積立の分の評価額の式を出す
        // if (spotUnits > 0 || preUnits > 0) {
        //   rowList.add(
        //     Text(
        //       '${endValue.toCurrency()} × ${monthlyUnits.toCurrency()}口 / ${endUnits.toCurrency()}口 = ${monthlyValue.toCurrency()}',
        //       style: formulaStyle,
        //     ),
        //   );
        // }

        // rowList.add(
        //   Text('${monthlyValue.toCurrency()} / ${monthlyCost.toCurrency()} = ${ratio.toStringAsFixed(4)}', style: formulaStyle),
        // );
        // 素直な見せ方：期間、積立の件数と口数、払った額 → 今の評価額
        // （今の評価額 ＝ 積立で買った口数 × 今の基準価額 ÷ 10,000。一覧の各行の式と同じ考え方）
        const TextStyle summaryStyle = TextStyle(fontSize: 12, color: Colors.orangeAccent);

        // 積立の1回目の注文日（2022年より前から持っていた rel は、記録の中の1回目）
        String firstMonthlyDate = '';
        for (final ToushiShintakuHistoryModel item in monthlyItemList) {
          if (firstMonthlyDate == '' || item.orderDate.compareTo(firstMonthlyDate) < 0) {
            firstMonthlyDate = item.orderDate;
          }
        }

        rowList.add(
          Text('${(firstMonthlyDate == '') ? '-' : firstMonthlyDate} 〜 ${_holdingDate(last)}', style: summaryStyle),
        );
        // 「払った額 → 今の評価額」を先に、口数をその下に出す（件数は上の段に出ているので出さない）
        // rowList.add(Text('積立 ${monthlyItemList.length}件　${monthlyUnits.toCurrency()}口', style: summaryStyle));
        rowList.add(Text('${monthlyCost.toCurrency()}円　→　${monthlyValue.toCurrency()}円', style: summaryStyle));
        rowList.add(Text('${monthlyUnits.toCurrency()}口', style: summaryStyle));
        rowList.add(
          Align(
            alignment: Alignment.centerRight,
            child: Text(
              '${(ratio * 100).toStringAsFixed(2)}%',
              style: const TextStyle(fontSize: 14, color: Colors.orangeAccent, fontWeight: FontWeight.bold),
            ),
          ),
        );

        // パーセントの下に、積立の評価額 - 積立の取得総額（＝儲け／損失の金額）を出す
        final int profit = monthlyValue - monthlyCost;
        rowList.add(
          Align(
            alignment: Alignment.centerRight,
            child: Text(
              '（${profit.abs().toCurrency()}円 ${(profit >= 0) ? '儲け' : '損失'}）',
              style: TextStyle(fontSize: 12, color: (profit >= 0) ? Colors.orangeAccent : Colors.redAccent),
            ),
          ),
        );

        // 成績からスポット購入の分を抜いたので、「スポット購入あり」の表示はいらなくなった
        // if (hasSpotPurchase) {
        //   rowList.add(
        //     const Align(
        //       alignment: Alignment.centerRight,
        //       // child: Text('スポット購入あり', style: TextStyle(fontSize: 12, color: Colors.lightBlueAccent)),
        //       child: Text('スポット購入あり（除いて計算）', style: TextStyle(fontSize: 12, color: Colors.lightBlueAccent)),
        //     ),
        //   );
        // }
      }
    }

    return rowList;
  }

  // 開始日・終了日の行を出さなくなったので、今は使っていない
  // /// 保有データ1日分の行（日付・取得総額・評価額。金額は右寄せで列をそろえる）
  // /// dateLabel を渡したときは、日付の代わりにその文字を出す（「それ以前」の行）
  // Widget _holdingRow({required ToushiShintakuModel model, required TextStyle style, String? dateLabel}) {
  //   return Row(
  //     children: <Widget>[
  //       // 日付の列の幅をそろえるため、「それ以前」も日付と同じ幅の場所に置く
  //       SizedBox(width: 80, child: Text(dateLabel ?? _holdingDate(model), style: style)),
  //       Expanded(
  //         child: Text(_yen(model.shutokuSougaku), style: style, textAlign: TextAlign.right),
  //       ),
  //       Expanded(
  //         child: Text(_yen(model.jikaHyoukagaku), style: style, textAlign: TextAlign.right),
  //       ),
  //     ],
  //   );
  // }

  /// 保有データの日付（yyyy-MM-dd）
  String _holdingDate(ToushiShintakuModel model) {
    return '${model.year}-${model.month.padLeft(2, '0')}-${model.day.padLeft(2, '0')}';
  }

  /// 「20,106 円」のような文字から、数字だけを取り出す（数字が無いときは null）
  int? _number(String value) {
    return int.tryParse(value.replaceAll(RegExp('[^0-9-]'), ''));
  }

  // 開始日・終了日の行を出さなくなったので、今は使っていない
  // /// 「20,106 円」のような文字を、数字だけ取り出して「20,106円」にそろえる（数字が無いときはそのまま）
  // String _yen(String value) {
  //   final int? number = int.tryParse(value.replaceAll(RegExp('[^0-9-]'), ''));
  //   return (number == null) ? value : '${number.toCurrency()}円';
  // }

  /// このカードの積立設定の積立指定日（ファンド名・口座区分・積立金額・支払方法が同じ積立設定を探す。無ければ null）
  int? _scheduledDay() {
    for (final AccumulationScheduleModel schedule in accumulationScheduleData) {
      if (schedule.fundName == rel.fundName &&
          schedule.accountKind == rel.accountKind &&
          schedule.orderPrice == rel.orderPrice &&
          _normalizePayMethod(schedule.payMethod) == _normalizePayMethod(rel.payMethod)) {
        return schedule.scheduledDay;
      }
    }

    return null;
  }

  /// 支払方法をそろえる（「楽天キャッシュ」と「楽天ペイ残高」は、楽天側の都合で名前が変わっただけなので同じとみなす）
  String _normalizePayMethod(String payMethod) => (payMethod == '楽天キャッシュ') ? '楽天ペイ残高' : payMethod;

  /// 年の見出し（年・件数・受渡金額の合計）
  Widget _yearHeader({required String year, required int count, required int total}) {
    return Container(
      margin: const EdgeInsets.only(top: 10, bottom: 4),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      color: Colors.white.withValues(alpha: 0.12),
      child: Row(
        children: <Widget>[
          Text(year, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
          const SizedBox(width: 10),
          Text('$count件', style: const TextStyle(fontSize: 12, color: Colors.grey)),
          // 年ごとの合計金額はいらなくなった
          // const Spacer(),
          // Text('${total.toCurrency()}円', style: const TextStyle(fontSize: 12, color: amountColor)),
        ],
      ),
    );
  }

  /// 取引1件分（注文日・id／受渡金額・支払方法／口座区分・「date」の紐付け）
  Widget _itemRow({required ToushiShintakuHistoryModel item}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: Colors.white.withValues(alpha: 0.15))),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              // Text(item.orderDate, style: const TextStyle(fontSize: 12)),
              // 注文日の右に、取引の種類（積立購入・再投資・スポット購入・償還）を出す
              // 償還（ファンドが終わってお金が戻ってきたもの）だけは、買ったものと違うので赤くする
              Row(
                children: <Widget>[
                  Text(item.orderDate, style: const TextStyle(fontSize: 12)),
                  const SizedBox(width: 8),
                  Text(
                    item.dealKind,
                    style: TextStyle(
                      fontSize: 11,
                      color: (item.dealKind == '償還') ? Colors.redAccent : Colors.white70,
                      fontWeight: (item.dealKind == '償還') ? FontWeight.bold : FontWeight.normal,
                    ),
                  ),
                ],
              ),
              Text(item.id.toString(), style: const TextStyle(fontSize: 11, color: Colors.grey)),
            ],
          ),
          Row(
            children: <Widget>[
              Text('${item.payPrice.toCurrency()}円', style: const TextStyle(fontSize: 12, color: amountColor)),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  item.payMethod,
                  style: const TextStyle(fontSize: 11, color: payMethodColor),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  item.accountKind,
                  style: const TextStyle(fontSize: 11, color: accountKindColor),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Text('date：${dateLinkMap[item] ?? '未設定'}', style: const TextStyle(fontSize: 11, color: Colors.grey)),
            ],
          ),
          // 受渡金額 ÷ 基準価額 × 10,000 ＝ 買えた口数（基準価額は 1万口あたりの値段）
          // 前は「受渡金額 ÷ (基準価額 / 10,000口)」の形にしていた（同じ計算だが、かっこがあって読みにくかった）
          Text(
            // '${item.payPrice.toCurrency()}円 ÷ (${item.kijunPrice.toCurrency()}円 / 10,000口) = ${item.suuryou.toCurrency()}口',
            '${item.payPrice.toCurrency()}円 ÷ ${item.kijunPrice.toCurrency()}円 × 10,000 = ${item.suuryou.toCurrency()}口',
            // style: const TextStyle(fontSize: 11, color: Colors.white70),
            style: const TextStyle(fontSize: 11, color: Colors.orangeAccent),
          ),
        ],
      ),
    );
  }
}
