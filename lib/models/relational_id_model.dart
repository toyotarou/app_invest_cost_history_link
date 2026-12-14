/// rel（relational_id）側のリストの1行分
class RelationalIdModel {
  const RelationalIdModel({
    required this.fundName,
    required this.accountKind,
    required this.orderPrice,
    required this.payMethod,
    required this.relationalId,
  });

  factory RelationalIdModel.fromJson(Map<String, dynamic> json) {
    return RelationalIdModel(
      fundName: (json['fund_name'] as String?) ?? '',
      accountKind: (json['account_kind'] as String?) ?? '',
      orderPrice: (json['order_price'] as int?) ?? 0,
      payMethod: (json['pay_method'] as String?) ?? '',
      relationalId: (json['relational_id'] as int?) ?? 0,
    );
  }

  final String fundName;
  final String accountKind;
  final int orderPrice;
  final String payMethod;
  final int relationalId;

  ///
  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'fund_name': fundName,
      'account_kind': accountKind,
      'order_price': orderPrice,
      'pay_method': payMethod,
      'relational_id': relationalId,
    };
  }
}
