import 'package:flutter/material.dart';

/// 「投資信託紐付け投入」のダイアログの中身
/// API に渡すデータ（id|rel|date/id|rel|date/...）を表示する（API はこのあと作る）
class DealHistoryLinkInputAlert extends StatelessWidget {
  const DealHistoryLinkInputAlert({super.key, required this.linkData, required this.count});

  /// API に渡すデータ（id|rel|date を / でつないだもの）
  final String linkData;

  /// データの件数
  final int count;

  ///
  @override
  Widget build(BuildContext context) {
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
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: <Widget>[const Text('投資信託紐付け投入'), Text('$count件')],
                ),
                Divider(color: Colors.white.withValues(alpha: 0.4), thickness: 5),
                Expanded(
                  child: SingleChildScrollView(
                    // 長押しで選んでコピーできるようにする
                    child: SelectableText(
                      (linkData == '') ? '投入するデータがありません' : linkData,
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
