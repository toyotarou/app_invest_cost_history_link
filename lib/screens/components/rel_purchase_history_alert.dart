import 'package:flutter/material.dart';

import '../../extensions/extensions.dart';
import '../../models/relational_id_model.dart';
import '../../models/toushi_shintaku_history_model.dart';
import '../parts/invest_dialog.dart';
import 'rel_suuryou_line_chart_alert.dart';

/// rel のカードのリストアイコンを押したときのダイアログの中身
/// その rel に紐付いている取引のうち、押したカードと注文金額・支払方法が同じもの（購入履歴）を、注文日の古い順に年ごとに区切って出す
class RelPurchaseHistoryAlert extends StatelessWidget {
  const RelPurchaseHistoryAlert({super.key, required this.rel, required this.itemList, required this.dateLinkMap});

  /// 押した rel のカードのデータ
  final RelationalIdModel rel;

  /// その rel に紐付いている取引
  final List<ToushiShintakuHistoryModel> itemList;

  /// 取引 → 「date」で紐付いている日付
  final Map<ToushiShintakuHistoryModel, String> dateLinkMap;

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
