import 'package:flutter/material.dart';

/// 「check: ○」を押したときのダイアログの中身
/// 紐付けが間違っているかもしれない取引（同じファンド名・口座区分なのに、ほかの取引と違う rel が付いているもの）を出す
class SuspiciousLinkAlert extends StatelessWidget {
  const SuspiciousLinkAlert({super.key, required this.rowList});

  /// 1件ずつの説明（id・日付・ファンド名・口座区分・今の rel・多い方の rel）
  final List<String> rowList;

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
                  children: <Widget>[const Text('紐付けの確認'), Text('${rowList.length}件')],
                ),
                Divider(color: Colors.white.withValues(alpha: 0.4), thickness: 5),
                const Text(
                  '同じファンド名・口座区分なのに、ほかの取引と違う rel が付いています',
                  style: TextStyle(fontSize: 11, color: Colors.grey),
                ),
                const SizedBox(height: 10),
                Expanded(
                  child: ListView.separated(
                    itemCount: rowList.length,
                    separatorBuilder: (BuildContext context, int index) =>
                        Divider(color: Colors.white.withValues(alpha: 0.2)),
                    itemBuilder: (BuildContext context, int index) =>
                        SelectableText(rowList[index], style: const TextStyle(fontSize: 12)),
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
