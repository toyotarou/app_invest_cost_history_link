extension StringEx on String {
  int toInt({int defaultValue = 0}) {
    return int.tryParse(this) ?? defaultValue;
  }
}

extension IntEx on int {
  /// 3桁ごとにカンマを入れる（例：1234567 → 1,234,567）
  String toCurrency() {
    return toString().replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+$)'), (Match m) => '${m[1]},');
  }
}
