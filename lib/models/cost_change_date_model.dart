/// 投資信託の取得総額（コスト）が前の日から変わった日
/// （lifetime の assets_detail_bar_chart_alert.dart で、棒グラフの上に緑色の数字が出る日）
class CostChangeDateModel {
  CostChangeDateModel({required this.date, required this.cost, required this.costDiff});

  factory CostChangeDateModel.fromJson(Map<String, dynamic> json) {
    return CostChangeDateModel(
      date: (json['date'] as String?) ?? '',
      cost: (json['cost'] as int?) ?? 0,
      costDiff: (json['cost_diff'] as int?) ?? 0,
    );
  }

  /// 日付（yyyy-MM-dd）
  final String date;

  /// その日の取得総額の合計
  final int cost;

  /// 前の日からの取得総額の増減（緑色の数字）
  final int costDiff;

  ///
  Map<String, dynamic> toJson() {
    return <String, dynamic>{'date': date, 'cost': cost, 'cost_diff': costDiff};
  }
}
