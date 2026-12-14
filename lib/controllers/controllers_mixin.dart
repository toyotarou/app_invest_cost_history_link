import 'package:flutter_riverpod/flutter_riverpod.dart';

import '_get_data/toushi_shintaku/toushi_shintaku.dart';
import '_get_data/toushi_shintaku_history/toushi_shintaku_history.dart';

mixin ControllersMixin<T extends ConsumerStatefulWidget> on ConsumerState<T> {
  //==========================================//

  ToushiShintakuHistoryState get toushiShintakuHistoryState => ref.watch(toushiShintakuHistoryProvider);

  ToushiShintakuHistory get toushiShintakuHistoryNotifier => ref.read(toushiShintakuHistoryProvider.notifier);

  //==========================================//

  ToushiShintakuState get toushiShintakuState => ref.watch(toushiShintakuProvider);

  ToushiShintaku get toushiShintakuNotifier => ref.read(toushiShintakuProvider.notifier);

  //==========================================//
}
