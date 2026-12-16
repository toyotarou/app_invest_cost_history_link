enum APIPath { getToushiShintakuDealHistory, getAllToushiShintakuData, insertInvestCostLink }

extension APIPathExtension on APIPath {
  /// API のパス文字列（enum 名と同一なので name をそのまま使う）
  String get value => name;
}
