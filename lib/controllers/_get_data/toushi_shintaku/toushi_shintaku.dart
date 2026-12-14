import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/http/client.dart';
import '../../../data/http/path.dart';
import '../../../models/cost_change_date_model.dart';
import '../../../models/toushi_shintaku_model.dart';
import '../../../utility/utility.dart';

/// lifetime の ToushiShintakuState（freezed）と同じ中身を手書きにしたもの
/// （costChangeDateList は、この app で「date」の右リストに使うために追加）
class ToushiShintakuState {
  const ToushiShintakuState({
    this.toushiShintakuList = const <ToushiShintakuModel>[],
    this.toushiShintakuMap = const <String, List<ToushiShintakuModel>>{},
    this.toushiShintakuRelationalMap = const <int, List<ToushiShintakuModel>>{},
    this.costChangeDateList = const <CostChangeDateModel>[],
  });

  final List<ToushiShintakuModel> toushiShintakuList;

  /// 日付（yyyy-MM-dd）→ その日の投資信託のデータ
  final Map<String, List<ToushiShintakuModel>> toushiShintakuMap;

  final Map<int, List<ToushiShintakuModel>> toushiShintakuRelationalMap;

  /// 取得総額が前の日から変わった日（古い順）
  final List<CostChangeDateModel> costChangeDateList;

  ///
  ToushiShintakuState copyWith({
    List<ToushiShintakuModel>? toushiShintakuList,
    Map<String, List<ToushiShintakuModel>>? toushiShintakuMap,
    Map<int, List<ToushiShintakuModel>>? toushiShintakuRelationalMap,
    List<CostChangeDateModel>? costChangeDateList,
  }) {
    return ToushiShintakuState(
      toushiShintakuList: toushiShintakuList ?? this.toushiShintakuList,
      toushiShintakuMap: toushiShintakuMap ?? this.toushiShintakuMap,
      toushiShintakuRelationalMap: toushiShintakuRelationalMap ?? this.toushiShintakuRelationalMap,
      costChangeDateList: costChangeDateList ?? this.costChangeDateList,
    );
  }
}

/// lifetime の @riverpod が自動生成していた toushiShintakuProvider を手書きにしたもの
final NotifierProvider<ToushiShintaku, ToushiShintakuState> toushiShintakuProvider =
    NotifierProvider<ToushiShintaku, ToushiShintakuState>(ToushiShintaku.new);

class ToushiShintaku extends Notifier<ToushiShintakuState> {
  final Utility utility = Utility();

  ///
  @override
  ToushiShintakuState build() {
    return const ToushiShintakuState();
  }

  //============================================== api

  ///
  Future<ToushiShintakuState> fetchAllToushiShintakuData() async {
    final HttpClient client = ref.read(httpClientProvider);

    try {
      final List<ToushiShintakuModel> list = <ToushiShintakuModel>[];
      final Map<String, List<ToushiShintakuModel>> map = <String, List<ToushiShintakuModel>>{};
      final Map<int, List<ToushiShintakuModel>> map2 = <int, List<ToushiShintakuModel>>{};

      final dynamic value = await client.post(path: APIPath.getAllToushiShintakuData);
      final List<dynamic> data = (value as Map<String, dynamic>)['data'] as List<dynamic>;

      for (final dynamic item in data) {
        final ToushiShintakuModel val = ToushiShintakuModel.fromJson(item as Map<String, dynamic>);

        list.add(val);

        (map['${val.year}-${val.month}-${val.day}'] ??= <ToushiShintakuModel>[]).add(val);

        (map2[val.relationalId] ??= <ToushiShintakuModel>[]).add(val);
      }

      return state.copyWith(
        toushiShintakuList: list,
        toushiShintakuMap: map,
        toushiShintakuRelationalMap: map2,
        costChangeDateList: _makeCostChangeDateList(map: map),
      );
    } catch (e) {
      utility.showError('予期せぬエラーが発生しました（toushi_shintaku）', error: e);
      rethrow; // これにより呼び出し元でキャッチできる
    }
  }

  ///
  Future<void> getAllToushiShintakuData() async {
    try {
      final ToushiShintakuState newState = await fetchAllToushiShintakuData();

      state = newState;
    } catch (_) {}
  }

  //============================================== api

  /// 取得総額が前の日から変わった日を集める
  /// lifetime の assets_detail_bar_chart_alert.dart と同じ計算：
  ///   ・日ごとに 時価評価額・取得総額 を合計する（時価評価額の合計が0の日は使わない）
  ///   ・前の日（使った日のうち1つ前）の取得総額との差が0でない日が、緑色の数字の出る日
  List<CostChangeDateModel> _makeCostChangeDateList({required Map<String, List<ToushiShintakuModel>> map}) {
    final List<CostChangeDateModel> result = <CostChangeDateModel>[];

    final List<String> sortedDates = map.keys.toList()..sort();

    int? prevCost;

    for (final String date in sortedDates) {
      int totalPrice = 0;
      int totalCost = 0;

      for (final ToushiShintakuModel model in map[date]!) {
        final int? price = int.tryParse(model.jikaHyoukagaku.replaceAll(',', '').replaceAll('円', '').trim());
        final int? cost = int.tryParse(model.shutokuSougaku.replaceAll(',', '').replaceAll('円', '').trim());

        if (price != null) {
          totalPrice += price;
        }

        if (cost != null) {
          totalCost += cost;
        }
      }

      if (totalPrice <= 0) {
        continue;
      }

      // 最初の日は比べる相手がないので、差は0
      final int costDiff = (prevCost == null) ? 0 : totalCost - prevCost;

      if (costDiff != 0) {
        result.add(CostChangeDateModel(date: date, cost: totalCost, costDiff: costDiff));
      }

      prevCost = totalCost;
    }

    return result;
  }
}
