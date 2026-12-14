import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'controllers/controllers_mixin.dart';
import 'screens/home_screen.dart';
import 'utility/utility.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 画面を縦向きに固定
  await SystemChrome.setPreferredOrientations(<DeviceOrientation>[
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  runApp(const AppRoot());
}

/// リフレッシュボタンで「完全初期表示」に戻すための土台（lifetime の AppRoot と同じ形）
/// lifetime は MyApp だけを作り直しているが、ここでは読み込んだデータも全部捨てたいので ProviderScope ごと作り直す
class AppRoot extends StatefulWidget {
  const AppRoot({super.key});

  @override
  State<AppRoot> createState() => AppRootState();
}

class AppRootState extends State<AppRoot> {
  Key _appKey = UniqueKey();

  /// home_screen.dart のリフレッシュボタンから呼ぶ（main.dart の中からは呼ばないので、lint の警告を止めておく）
  // ignore: unreachable_from_main
  void restartApp() => setState(() => _appKey = UniqueKey());

  ///
  @override
  Widget build(BuildContext context) {
    return ProviderScope(key: _appKey, child: const MyApp());
  }
}

class MyApp extends ConsumerStatefulWidget {
  const MyApp({super.key});

  @override
  ConsumerState<MyApp> createState() => _MyAppState();
}

class _MyAppState extends ConsumerState<MyApp> with ControllersMixin<MyApp> {
  ///
  @override
  void initState() {
    super.initState();

    toushiShintakuHistoryNotifier.getAllToushiShintakuHistoryData();
    toushiShintakuNotifier.getAllToushiShintakuData();
  }

  ///
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      // Utility.showError() のスナックバー表示に使う
      scaffoldMessengerKey: NavigationService.scaffoldMessengerKey,

      // 黒ベースの画面にする
      theme: ThemeData.dark(),

      debugShowCheckedModeBanner: false,
      home: const HomeScreen(),
    );
  }
}
