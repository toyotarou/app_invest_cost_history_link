/// 積立設定の1件分（証券会社の「積立設定一覧」の1行）
/// 毎月何日に、どのファンドを、どの支払方法で、いくら、どの口座で積み立てるか
class AccumulationScheduleModel {
  const AccumulationScheduleModel({
    required this.fundName,
    required this.payMethod,
    required this.orderPrice,
    required this.accountKind,
    required this.scheduledDay,
  });

  /// ファンド名（取引履歴の fund_name と同じ書き方）
  final String fundName;

  /// 支払方法（引落方法。「証券口座」「クレジットカード決済」「楽天ペイ残高」）
  final String payMethod;

  /// 積立金額
  final int orderPrice;

  /// 口座区分（「特定」「NISAつみたて投資枠」「NISA成長投資枠」）
  final String accountKind;

  /// 積立指定日（毎月何日か）
  final int scheduledDay;
}
