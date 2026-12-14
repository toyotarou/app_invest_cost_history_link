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
  });

  final List<ToushiShintakuHistoryModel> toushiShintakuHistoryList;

  final Map<String, List<ToushiShintakuHistoryModel>> toushiShintakuHistoryMap;

  final Map<String, List<ToushiShintakuHistoryModel>> toushiShintakuHistoryCostDateMap;

  ///
  ToushiShintakuHistoryState copyWith({
    List<ToushiShintakuHistoryModel>? toushiShintakuHistoryList,
    Map<String, List<ToushiShintakuHistoryModel>>? toushiShintakuHistoryMap,
    Map<String, List<ToushiShintakuHistoryModel>>? toushiShintakuHistoryCostDateMap,
  }) {
    return ToushiShintakuHistoryState(
      toushiShintakuHistoryList: toushiShintakuHistoryList ?? this.toushiShintakuHistoryList,
      toushiShintakuHistoryMap: toushiShintakuHistoryMap ?? this.toushiShintakuHistoryMap,
      toushiShintakuHistoryCostDateMap: toushiShintakuHistoryCostDateMap ?? this.toushiShintakuHistoryCostDateMap,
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

      final dynamic value = await client.post(path: APIPath.getToushiShintakuDealHistory);
      final List<dynamic> data = (value as Map<String, dynamic>)['data'] as List<dynamic>;

      for (final dynamic item in data) {
        final ToushiShintakuHistoryModel val = ToushiShintakuHistoryModel.fromJson(item as Map<String, dynamic>);

        list.add(val);

        (map['${val.relationalId}'] ??= <ToushiShintakuHistoryModel>[]).add(val);

        (map2[val.costChangeDate] ??= <ToushiShintakuHistoryModel>[]).add(val);
      }

      return state.copyWith(
        toushiShintakuHistoryList: list,
        toushiShintakuHistoryMap: map,
        toushiShintakuHistoryCostDateMap: map2,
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
