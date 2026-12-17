import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/http/client.dart';
import '../../../data/http/path.dart';
import '../../../models/toushi_shintaku_history_model.dart';
import '../../../utility/utility.dart';

/// lifetime の ToushiShintakuHistoryState（freezed）と同じ中身を、手書きのクラスにしたもの
class ToushiShintakuHistoryState {
  const ToushiShintakuHistoryState({
    this.toushiShintakuHistoryList = const <ToushiShintakuHistoryModel>[],
    this.toushiShintakuHistoryMap = const <String, List<ToushiShintakuHistoryModel>>{},
    this.toushiShintakuHistoryCostDateMap = const <String, List<ToushiShintakuHistoryModel>>{},
    this.spotRelationalIdSet = const <int>{},
    this.spotItemMap = const <int, List<ToushiShintakuHistoryModel>>{},
  });

  final List<ToushiShintakuHistoryModel> toushiShintakuHistoryList;

  final Map<String, List<ToushiShintakuHistoryModel>> toushiShintakuHistoryMap;

  final Map<String, List<ToushiShintakuHistoryModel>> toushiShintakuHistoryCostDateMap;

  /// スポット購入がある relational_id（スポット購入の取引そのものはリストに入れないが、「スポット購入あり」と出すために覚えておく）
  final Set<int> spotRelationalIdSet;

  /// relational_id → スポット購入の取引（成績を「毎月の積立だけ」にするとき、スポット購入の口数・金額を引くために使う）
  final Map<int, List<ToushiShintakuHistoryModel>> spotItemMap;

  ///
  ToushiShintakuHistoryState copyWith({
    List<ToushiShintakuHistoryModel>? toushiShintakuHistoryList,
    Map<String, List<ToushiShintakuHistoryModel>>? toushiShintakuHistoryMap,
    Map<String, List<ToushiShintakuHistoryModel>>? toushiShintakuHistoryCostDateMap,
    Set<int>? spotRelationalIdSet,
    Map<int, List<ToushiShintakuHistoryModel>>? spotItemMap,
  }) {
    return ToushiShintakuHistoryState(
      toushiShintakuHistoryList: toushiShintakuHistoryList ?? this.toushiShintakuHistoryList,
      toushiShintakuHistoryMap: toushiShintakuHistoryMap ?? this.toushiShintakuHistoryMap,
      toushiShintakuHistoryCostDateMap: toushiShintakuHistoryCostDateMap ?? this.toushiShintakuHistoryCostDateMap,
      spotRelationalIdSet: spotRelationalIdSet ?? this.spotRelationalIdSet,
      spotItemMap: spotItemMap ?? this.spotItemMap,
    );
  }
}

/// lifetime の @riverpod が自動生成していた toushiShintakuHistoryProvider を、手書きにしたもの
/// （autoDispose ではないので、lifetime の ref.keepAlive() と同じく破棄されない）
final NotifierProvider<ToushiShintakuHistory, ToushiShintakuHistoryState> toushiShintakuHistoryProvider =
    NotifierProvider<ToushiShintakuHistory, ToushiShintakuHistoryState>(ToushiShintakuHistory.new);

class ToushiShintakuHistory extends Notifier<ToushiShintakuHistoryState> {
  final Utility utility = Utility();

  ///
  @override
  ToushiShintakuHistoryState build() {
    return const ToushiShintakuHistoryState();
  }

  //============================================== api

  ///
  Future<ToushiShintakuHistoryState> fetchAllToushiShintakuHistoryData() async {
    final HttpClient client = ref.read(httpClientProvider);

    try {
      final List<ToushiShintakuHistoryModel> list = <ToushiShintakuHistoryModel>[];
      final Map<String, List<ToushiShintakuHistoryModel>> map = <String, List<ToushiShintakuHistoryModel>>{};
      final Map<String, List<ToushiShintakuHistoryModel>> map2 = <String, List<ToushiShintakuHistoryModel>>{};
      final Set<int> spotRelationalIdSet = <int>{};
      final Map<int, List<ToushiShintakuHistoryModel>> spotItemMap = <int, List<ToushiShintakuHistoryModel>>{};

      final dynamic value = await client.post(path: APIPath.getToushiShintakuDealHistory);
      final List<dynamic> data = (value as Map<String, dynamic>)['data'] as List<dynamic>;

      for (final dynamic item in data) {
        final ToushiShintakuHistoryModel val = ToushiShintakuHistoryModel.fromJson(item as Map<String, dynamic>);

        // relational_id・cost_change_date が 777 か 999 の取引（2021年の分・対象外にした分）は、この app では完全に無視する
        // （左右のリスト・「最終：」の日付・買ったことがあるかの判定・購入履歴のどれにも使わない）
        if (val.relationalId == 777 ||
            val.relationalId == 999 ||
            val.costChangeDate == '777' ||
            val.costChangeDate == '999') {
          continue;
        }

        // スポット購入（一度きりの買い付け）と償還（ファンドが終わって戻ってきたお金）も、
        // この app（毎月の定期購入の紐付け）では完全に無視する
        // if (val.dealKind == 'スポット購入') {
        if (val.dealKind == 'スポット購入' || val.dealKind == '償還') {
          // スポット購入があった relational_id だけは覚えておく（購入履歴に「スポット購入あり」と出すため）
          if (val.dealKind == 'スポット購入' && val.relationalId != 0) {
            spotRelationalIdSet.add(val.relationalId);
            (spotItemMap[val.relationalId] ??= <ToushiShintakuHistoryModel>[]).add(val);
          }

          continue;
        }

        list.add(val);

        (map['${val.relationalId}'] ??= <ToushiShintakuHistoryModel>[]).add(val);

        (map2[val.costChangeDate] ??= <ToushiShintakuHistoryModel>[]).add(val);
      }

      return state.copyWith(
        toushiShintakuHistoryList: list,
        toushiShintakuHistoryMap: map,
        toushiShintakuHistoryCostDateMap: map2,
        spotRelationalIdSet: spotRelationalIdSet,
        spotItemMap: spotItemMap,
      );
    } catch (e) {
      utility.showError('予期せぬエラーが発生しました（toushi_shintaku_history）', error: e);
      rethrow; // これにより呼び出し元でキャッチできる
    }
  }

  ///
  Future<void> getAllToushiShintakuHistoryData() async {
    try {
      final ToushiShintakuHistoryState newState = await fetchAllToushiShintakuHistoryData();

      state = newState;
    } catch (_) {}
  }

  //============================================== api
}
