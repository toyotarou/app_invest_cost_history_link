import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

// rel のデータは取引履歴から作るようにしたので、今は使っていない
// import '../const/relational_id_data.dart';

// 絞り込んだ一覧から日付を取るようにしたので、今は使っていない
// import '../controllers/_get_data/toushi_shintaku/toushi_shintaku.dart';
import '../controllers/_get_data/toushi_shintaku_history/toushi_shintaku_history.dart';
import '../controllers/controllers_mixin.dart';
import '../data/http/client.dart';
import '../data/http/path.dart';
import '../enums/right_list_kind.dart';
import '../extensions/extensions.dart';
import '../main.dart';
import '../models/cost_change_date_model.dart';
import '../models/relational_id_model.dart';
import '../models/toushi_shintaku_history_model.dart';
import '../models/toushi_shintaku_model.dart';

// 投入のあとのスナックバー（NavigationService）で使う
import '../utility/utility.dart';

// 投入データをダイアログに出すのはやめて、API に送るようにしたので、今は使っていない
// import 'components/deal_history_link_input_alert.dart';
import 'components/rel_purchase_history_alert.dart';
import 'components/suspicious_link_alert.dart';
import 'parts/card_icon_button.dart';
import 'parts/cost_change_date_card.dart';
import 'parts/error_dialog.dart';
import 'parts/filter_button.dart';
import 'parts/invest_dialog.dart';
import 'parts/link_dot.dart';
import 'parts/link_painter.dart';
import 'parts/link_text.dart';
import 'parts/year_month_filter.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> with ControllersMixin<HomeScreen> {
  /// 左リストのアイテム1つの高さ（固定にすることで、画面外のアイテムの位置も計算できる）
  static const double leftItemExtent = 212;

  /// 右リストのアイテム1つの高さ（左とは別に変えられる）
  static const double rightItemExtent = 176;

  /// 右の date のリストのアイテム1つの高さ（中身が少ないので、rel の7割くらい）
  static const double dateItemExtent = 80;

  /// 丸の半径
  // 丸の半径は LinkDot（parts/link_dot.dart）の radius（10）に移した
  // static const double dotRadius = 10;

  /// リストの端から丸の中心までの距離（margin 8 + border 2 + 余白 4 + 左右のpadding 6 + 半径 10）
  static const double dotInset = 30;

  /// 左リストと右リストの間の隙間（線を引く場所）
  static const double listGap = 24;

  /// 左リストを狭めて、右リストに回す幅（今は隙間と同じ幅）
  static const double widthGivenToRight = listGap;

  /// 左右のリストの上の、年・月の絞り込みボタンの場所の高さ（上下の余白2 + (余白4 + ボタン28 + 余白4) × 2段）
  static const double filterAreaHeight = 76;

  /// 右リストの上の、「rel」「date」「line disp」ボタンの場所の高さ（上下の余白6 + ボタン28 + 間8 + ボタン28）
  static const double rightButtonAreaHeight = 76;

  /// 左リストの上の「linked: ○/○」と「hide linked」ボタンの段の高さ（文字の段 22 + ボタン 28 + 下の余白 6）
  // static const double leftHeaderHeight = 24;
  static const double leftHeaderHeight = 56;

  /// 「rel」のボタンと線の色（ピンク）
  static const Color relColor = Colors.pinkAccent;

  /// 左右のカードの金額の文字色（ピンク）
  static const Color amountColor = Color(0xFFFBB6CE);

  /// 左右のカードの支払方法（「証券口座」など）の文字色（ライトグリーン）
  static const Color payMethodColor = Colors.lightGreen;

  /// 左右のカードの口座区分（「NISA成長投資枠」など）の文字色（ライトブルー）
  static const Color accountKindColor = Colors.lightBlue;

  /// 紐付いているカードの背景色（うすい黄色）
  static Color linkedCardColor = Colors.yellowAccent.withValues(alpha: 0.2);

  /// 「date」のボタンと線の色（水色）
  static const Color dateColor = Colors.lightBlueAccent;

  /// 「最後に買ってから何か月たったか」（毎月買っているはずなので、これだけ買っていなければ止めたものとして、右リストに出さない）
  static const int stoppedMonths = 3;

  /// rel 側のリストのデータ（取引履歴の relational_id ごとに1件。relational_id の小さい順）
  /// 前は relational_id_data.dart の静的データだった
  List<RelationalIdModel> relationalIdData = <RelationalIdModel>[];

  /// 右リストに表示しているもの（null はまだどちらも押していない）
  RightListKind? rightListKind = RightListKind.relationalId;

  /// 線を表示するか（「line disp」ボタンで切り替える）
  bool showLines = true;

  /// 右の rel のカードの目のアイコンで選んだカード（このカードの線だけを引く。null は全部引く）
  /// relational_id_data.dart の何番目か
  int? focusedRelIndex;

  /// 右カードの虫メガネで選んだカード（relational_id_data.dart の何番目か）。いくつでも追加で選べる
  /// 左リストで、選んだカードのどれかとファンド名・注文金額・支払方法の全部が同じ取引の枠を黄色にする
  final Set<int> searchRelIndexSet = <int>{};

  /// 左のカードの目で選んだ取引（追加で何枚でも選べる）。右の rel のカードで、ファンド名・注文金額・口座区分・支払方法が全部同じものの枠を黄色にする
  final Set<ToushiShintakuHistoryModel> leftEyeSet = <ToushiShintakuHistoryModel>{};

  /// 左のカードの「＋」で選んだ取引（受渡金額を足していく）
  final Set<ToushiShintakuHistoryModel> plusSet = <ToushiShintakuHistoryModel>{};

  /// 「hide linked」ボタンで、今表示している右リスト（rel／date）で紐付け済みの取引を左リストから外しているか
  /// （年と月の両方を選んでいるときだけ効く）
  bool hideLinked = false;

  /// 「投資信託紐付け投入」で API に送っている最中か（続けて押して二重に送らないため）
  bool inserting = false;

  /// リストのアイコンを押して、購入履歴のダイアログを開いている rel のカード（relationalIdData の何番目か）。null は開いていない
  int? historyRelIndex;

  /// 紐付け（左の取引データ → 右のindex）
  /// 絞り込みで左リストの並び（index）が変わっても紐付けが崩れないように、index ではなく取引データをキーにする
  final Map<ToushiShintakuHistoryModel, int> links = <ToushiShintakuHistoryModel, int>{};

  /// 「date」の右リストで紐付けた日付（左の取引データ → 日付）。「date」の右リストを作るときに使う
  final Map<ToushiShintakuHistoryModel, String> dateLinks = <ToushiShintakuHistoryModel, String>{};

  /// 画面でタップして紐付けた取引（線はこれだけに引く。テーブルから入れた初期値には線を引かない）
  final Set<ToushiShintakuHistoryModel> relLinkedOnScreen = <ToushiShintakuHistoryModel>{};
  final Set<ToushiShintakuHistoryModel> dateLinkedOnScreen = <ToushiShintakuHistoryModel>{};

  /// 絞り込みで選ばれている年・月（null は絞り込みなし）
  int? selectedYear;
  int? selectedMonth;

  final ScrollController leftController = ScrollController();
  final ScrollController rightController = ScrollController();

  /// 選択中の右アイテムのindex（赤丸をタップしたもの）
  int? selectedRight;

  double leftWidth = 0;
  double rightStart = 0;

  ///
  @override
  void initState() {
    super.initState();

    // 取引履歴を読み込んだら、テーブルに入っている relational_id・cost_change_date を紐付けの初期値にする
    // （画面の作り直しは、取引履歴を watch しているので自動で行われる）
    ref.listenManual<ToushiShintakuHistoryState>(toushiShintakuHistoryProvider, (
      ToushiShintakuHistoryState? previous,
      ToushiShintakuHistoryState next,
    ) {
      relationalIdData = _makeRelationalIdData(list: next.toushiShintakuHistoryList);

      _setLinksFromTable(list: next.toushiShintakuHistoryList);
    }, fireImmediately: true);
  }

  // 前の作り方：relational_id ごとに1枚（同じ rel の中に、金額・支払方法の違う積み立て方がいくつかあることに対応できなかった）
  // /// 取引履歴から rel 側のリストのデータを作る
  // /// relational_id ごとに、注文日が一番新しい取引（同じ日なら id の大きい方）のファンド名・口座区分・注文金額・支払方法を使う
  // /// relational_id が無い（0）取引と、777・999 は入れない
  // List<RelationalIdModel> _makeRelationalIdData({required List<ToushiShintakuHistoryModel> list}) {
  //   final Map<int, ToushiShintakuHistoryModel> latestMap = <int, ToushiShintakuHistoryModel>{};

  //   for (final ToushiShintakuHistoryModel item in list) {
  //     if (item.relationalId == 0 || item.relationalId == 777 || item.relationalId == 999) {
  //       continue;
  //     }

  //     final ToushiShintakuHistoryModel? latest = latestMap[item.relationalId];
  //     if (latest == null ||
  //         item.orderDate.compareTo(latest.orderDate) > 0 ||
  //         (item.orderDate == latest.orderDate && item.id > latest.id)) {
  //       latestMap[item.relationalId] = item;
  //     }
  //   }

  //   final List<int> relationalIdList = latestMap.keys.toList()..sort();

  //   return relationalIdList.map((int relationalId) {
  //     final ToushiShintakuHistoryModel item = latestMap[relationalId]!;
  //     return RelationalIdModel(
  //       fundName: item.fundName,
  //       accountKind: item.accountKind,
  //       orderPrice: item.orderPrice,
  //       payMethod: item.payMethod,
  //       relationalId: relationalId,
  //     );
  //   }).toList();
  // }

  /// 取引履歴から rel 側のリストのデータ（右リストのカード）を作る
  /// 積み立て方（relational_id × 注文金額 × 支払方法）ごとに1枚にする（例：110 はクレジットカード 10,000円 と 証券口座 20,000円 の2枚）
  /// 支払方法の「楽天キャッシュ」と「楽天ペイ残高」は同じとみなす。カードに出す支払方法は、いちばん新しい取引のもの
  /// relational_id が無い（0）取引、777・999、cost_change_date が 777 の取引（2021年の分）は入れない
  List<RelationalIdModel> _makeRelationalIdData({required List<ToushiShintakuHistoryModel> list}) {
    final Map<String, ToushiShintakuHistoryModel> latestMap = <String, ToushiShintakuHistoryModel>{};

    for (final ToushiShintakuHistoryModel item in list) {
      if (item.relationalId == 0 || item.relationalId == 777 || item.relationalId == 999) {
        continue;
      }

      if (item.costChangeDate == '777') {
        continue;
      }

      final String key = _cardKey(
        relationalId: item.relationalId,
        orderPrice: item.orderPrice,
        payMethod: item.payMethod,
      );

      final ToushiShintakuHistoryModel? latest = latestMap[key];
      if (latest == null ||
          item.orderDate.compareTo(latest.orderDate) > 0 ||
          (item.orderDate == latest.orderDate && item.id > latest.id)) {
        latestMap[key] = item;
      }
    }

    // relational_id の小さい順、同じ relational_id の中は注文金額の小さい順
    final List<ToushiShintakuHistoryModel> latestList = latestMap.values.toList()
      ..sort((ToushiShintakuHistoryModel a, ToushiShintakuHistoryModel b) {
        final int compare = a.relationalId.compareTo(b.relationalId);
        if (compare != 0) {
          return compare;
        }

        final int comparePrice = a.orderPrice.compareTo(b.orderPrice);
        return (comparePrice != 0) ? comparePrice : a.payMethod.compareTo(b.payMethod);
      });

    return latestList.map((ToushiShintakuHistoryModel item) {
      return RelationalIdModel(
        fundName: item.fundName,
        accountKind: item.accountKind,
        orderPrice: item.orderPrice,
        payMethod: item.payMethod,
        relationalId: item.relationalId,
      );
    }).toList();
  }

  /// 保有データ（t_toushi_shintaku_datas）全体の、いちばん古い日（yyyy-MM-dd）
  String _holdingRecordStartDate() {
    String startDate = '';
    for (final ToushiShintakuModel model in toushiShintakuState.toushiShintakuList) {
      final String date = '${model.year}-${model.month.padLeft(2, '0')}-${model.day.padLeft(2, '0')}';
      if (startDate == '' || date.compareTo(startDate) < 0) {
        startDate = date;
      }
    }

    return startDate;
  }

  /// 右リストのカードを見分ける文字列（relational_id × 注文金額 × 支払方法。楽天キャッシュは楽天ペイ残高にそろえる）
  String _cardKey({required int relationalId, required int orderPrice, required String payMethod}) {
    final String normalizedPayMethod = (payMethod == '楽天キャッシュ') ? '楽天ペイ残高' : payMethod;

    return '$relationalId|$orderPrice|$normalizedPayMethod';
  }

  /// 右リストのカードのキー
  String _relCardKey(RelationalIdModel rel) {
    return _cardKey(relationalId: rel.relationalId, orderPrice: rel.orderPrice, payMethod: rel.payMethod);
  }

  /// 取引が、この右リストのカードの積み立て方か
  /// relational_id が入っている取引は relational_id・注文金額・支払方法で、
  /// まだ入っていない取引は ファンド名・口座区分・注文金額・支払方法で見る
  bool _isCardItem({required ToushiShintakuHistoryModel item, required RelationalIdModel rel}) {
    if (item.orderPrice != rel.orderPrice || !_isSamePayMethod(item.payMethod, rel.payMethod)) {
      return false;
    }

    if (item.relationalId == rel.relationalId) {
      return true;
    }

    return item.relationalId == 0 && item.fundName == rel.fundName && item.accountKind == rel.accountKind;
  }

  /// 支払方法が同じか（「楽天キャッシュ」と「楽天ペイ残高」は、楽天側の都合で名前が変わっただけなので同じとみなす）
  bool _isSamePayMethod(String a, String b) {
    String normalize(String payMethod) => (payMethod == '楽天キャッシュ') ? '楽天ペイ残高' : payMethod;

    return normalize(a) == normalize(b);
  }

  /// テーブルに入っている紐付けを、links（rel）・dateLinks（date）に入れる
  /// （画面で紐付けを変えたものは上書きしない）
  void _setLinksFromTable({required List<ToushiShintakuHistoryModel> list}) {
    for (final ToushiShintakuHistoryModel item in list) {
      // rel：relational_id・注文金額・支払方法が同じカードがあるときだけ
      if (item.relationalId != 0) {
        // final int relIndex = relationalIdData.indexWhere(
        //   (RelationalIdModel rel) => rel.relationalId == item.relationalId,
        // );
        final String key = _cardKey(
          relationalId: item.relationalId,
          orderPrice: item.orderPrice,
          payMethod: item.payMethod,
        );
        final int relIndex = relationalIdData.indexWhere((RelationalIdModel rel) => _relCardKey(rel) == key);

        if (relIndex >= 0) {
          links.putIfAbsent(item, () => relIndex);
        }
      }

      // date：cost_change_date が入っているとき
      if (item.costChangeDate != '') {
        dateLinks.putIfAbsent(item, () => item.costChangeDate);
      }
    }
  }

  @override
  void dispose() {
    leftController.dispose();
    rightController.dispose();
    super.dispose();
  }

  ///
  void _onTapRed(int rightIndex) {
    setState(() {
      // 同じ赤丸をもう一度タップしたら選択解除
      selectedRight = (selectedRight == rightIndex) ? null : rightIndex;
    });
  }

  ///
  void _onTapBlue(ToushiShintakuHistoryModel item) {
    if (selectedRight == null) {
      return;
    }

    setState(() {
      switch (rightListKind) {
        case RightListKind.relationalId:
          links[item] = selectedRight!;
          relLinkedOnScreen.add(item);

        case RightListKind.date:
          // 右リストは年・月で絞り込んでいるので、絞り込んだ一覧の何番目かで日付を取る
          dateLinks[item] = _makeDateList()[selectedRight!].date;
          dateLinkedOnScreen.add(item);

        case null:
          break;
      }

      // 紐付けたら選択を解除する（次に赤をタップすれば、すぐ選択できる）
      selectedRight = null;
    });
  }

  ///
  void _onTapYear(int year) {
    setState(() {
      // 同じ年をもう一度押したら絞り込みを外す
      selectedYear = (selectedYear == year) ? null : year;
    });

    _resetLeftScroll();
    _resetRightListOnFilterChange();
  }

  ///
  void _onTapMonth(int month) {
    setState(() {
      // 同じ月をもう一度押したら絞り込みを外す
      selectedMonth = (selectedMonth == month) ? null : month;
    });

    _resetLeftScroll();
    _resetRightListOnFilterChange();
  }

  /// 絞り込みを変えたら、右リスト（「rel」「date」とも）も中身が変わるので、一番上に戻して赤丸の選択を外す
  void _resetRightListOnFilterChange() {
    setState(() => selectedRight = null);

    if (rightController.hasClients) {
      rightController.jumpTo(0);
    }
  }

  /// 絞り込みを変えたら、左リストを一番上に戻す
  void _resetLeftScroll() {
    if (leftController.hasClients) {
      leftController.jumpTo(0);
    }
  }

  /// 左リストに出す取引データ（並べ替え＋年・月の絞り込み）
  List<ToushiShintakuHistoryModel> _makeLeftList() {
    // 注文日 → ファンド名 → 口座区分 → 注文金額 の順に並べる
    final List<ToushiShintakuHistoryModel> sorted =
        <ToushiShintakuHistoryModel>[
          // cost_change_date が「777」の取引（2021年の分）は表示しない
          ...toushiShintakuHistoryState.toushiShintakuHistoryList.where(
            (ToushiShintakuHistoryModel item) => item.costChangeDate != '777',
          ),
        ]..sort((ToushiShintakuHistoryModel a, ToushiShintakuHistoryModel b) {
          int result = a.orderDate.compareTo(b.orderDate);
          if (result != 0) {
            return result;
          }

          result = a.fundName.compareTo(b.fundName);
          if (result != 0) {
            return result;
          }

          result = a.accountKind.compareTo(b.accountKind);
          if (result != 0) {
            return result;
          }

          return a.orderPrice.compareTo(b.orderPrice);
        });

    // order_date は「2026-10-05」の形
    return sorted.where((ToushiShintakuHistoryModel item) => _isSelectedYearMonth(item.orderDate)).toList();
  }

  /// 「date」の右リストに出す日（左リストと同じ年・月の絞り込み）
  List<CostChangeDateModel> _makeDateList() {
    return toushiShintakuState.costChangeDateList
        .where((CostChangeDateModel costChange) => _isSelectedYearMonth(costChange.date))
        .toList();
  }

  /// 日付（yyyy-MM-dd）が、年・月のボタンで選んだものに当てはまるか（選んでいなければ全部当てはまる）
  bool _isSelectedYearMonth(String date) {
    final String yearStr = (selectedYear == null) ? '' : selectedYear.toString();
    final String monthStr = (selectedMonth == null) ? '' : selectedMonth.toString().padLeft(2, '0');

    if (selectedYear != null && !date.startsWith('$yearStr-')) {
      return false;
    }

    if (selectedMonth != null && (date.length < 7 || date.substring(5, 7) != monthStr)) {
      return false;
    }

    return true;
  }

  @override
  Widget build(BuildContext context) {
    // その年・月の取引全部（紐付け済みの数・投入データ・右カードの件数は、こちらで数える）
    // final List<ToushiShintakuHistoryModel> leftList = _makeLeftList();
    final List<ToushiShintakuHistoryModel> periodLeftList = _makeLeftList();

    // 左リストに出す取引（「hide linked」を押しているときは、紐付け済みの取引を外す）
    final List<ToushiShintakuHistoryModel> leftList = (hideLinked && selectedYear != null && selectedMonth != null)
        ? periodLeftList.where((ToushiShintakuHistoryModel item) => !_isLinkedNow(item)).toList()
        : periodLeftList;

    // 「rel」の右リストに出すもの（relational_id_data.dart の何番目か）と、その何番目 → 右リストで上から何番目か
    final List<int> relIndexList = _makeRelIndexList(leftList: leftList);
    final Map<int, int> relPositionMap = <int, int>{};
    for (int position = 0; position < relIndexList.length; position++) {
      relPositionMap[relIndexList[position]] = position;
    }

    // 今表示している左リストの中で、紐付けがあるもの（左のindex → 右のindex）。線を引くのに使う
    // （今表示している右リスト「rel」「date」の紐付けだけ線を引く）
    final Map<int, int> visibleLinks = <int, int>{};

    // 「date」の右リストで、日付 → 何番目か
    final Map<String, int> dateIndexMap = <String, int>{};
    final List<CostChangeDateModel> costChangeDateList = _makeDateList();
    for (int j = 0; j < costChangeDateList.length; j++) {
      dateIndexMap[costChangeDateList[j].date] = j;
    }

    // 年と月の両方を選んでいるときは、テーブルに入っている（投入済みの）紐付けにも線を引く
    // それ以外（年だけ・月だけ・どちらも選んでいない）は、画面でタップして紐付けたものだけ線を引く
    // （年だけで引くと線が多すぎるため）
    // final bool yearOrMonthSelected = selectedYear != null || selectedMonth != null;
    final bool yearAndMonthSelected = selectedYear != null && selectedMonth != null;

    // 目のアイコンで、今表示している右リスト（「rel」「date」）のカードを選んでいるか
    // （目が出ているのは、年と月の両方を選んでいるときだけ）
    // （「date」のカードには目が無い）
    final bool focusActive =
        yearAndMonthSelected && rightListKind == RightListKind.relationalId && focusedRelIndex != null;

    // visibleLinks のうち、画面でタップして紐付けたものだけ（「line disp」がオフのときに使う）
    final Map<int, int> onScreenVisibleLinks = <int, int>{};

    for (int i = 0; i < leftList.length; i++) {
      int? rightIndex;

      switch (rightListKind) {
        case RightListKind.relationalId:
          final bool drawRel = yearAndMonthSelected || relLinkedOnScreen.contains(leftList[i]);
          final int? linkedRelIndex = drawRel ? links[leftList[i]] : null;
          // 目のアイコンで1つのカードを選んでいるときは、そのカードの線だけ引く（目が出ている、年と月の両方を選んでいるときだけ）
          final int? relIndex = (yearAndMonthSelected && focusedRelIndex != null && linkedRelIndex != focusedRelIndex)
              ? null
              : linkedRelIndex;
          rightIndex = (relIndex == null) ? null : relPositionMap[relIndex];

        case RightListKind.date:
          final bool drawDate = yearAndMonthSelected || dateLinkedOnScreen.contains(leftList[i]);
          final String? date = drawDate ? dateLinks[leftList[i]] : null;
          rightIndex = (date == null) ? null : dateIndexMap[date];

        case null:
          rightIndex = null;
      }

      if (rightIndex != null) {
        visibleLinks[i] = rightIndex;

        // 画面でタップして紐付けた線は、「line disp」がオフでも出す
        final bool linkedOnScreen = (rightListKind == RightListKind.date)
            ? dateLinkedOnScreen.contains(leftList[i])
            : relLinkedOnScreen.contains(leftList[i]);
        if (linkedOnScreen) {
          onScreenVisibleLinks[i] = rightIndex;
        }
      }
    }

    return Scaffold(
      appBar: AppBar(
        // title: const Text('投資信託リレーショナルリンク'),
        title: const Text('Monthly Fund Linker'),
        // リストをスクロールしても、タイトルの帯の色が変わらないようにする
        // （scrolledUnderElevation: 0 だけでは変わってしまったので、スクロールの知らせを AppBar が受け取らないようにする）
        scrolledUnderElevation: 0,
        notificationPredicate: (ScrollNotification notification) => false,
        actions: <Widget>[
          // 押したら、データの読み込みからやり直して「完全初期表示」に戻す
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => context.findAncestorStateOfType<AppRootState>()?.restartApp(),
          ),
        ],
      ),
      // 画面の下（ナビゲーションバー）にリストが埋まらないようにする
      body: SafeArea(
        top: false,
        child: Column(
          children: <Widget>[
            // 年・月の絞り込みボタンは、左右のリストの上に、画面の幅いっぱいで置く
            SizedBox(
              height: filterAreaHeight,
              child: YearMonthFilter(
                selectedYear: selectedYear,
                selectedMonth: selectedMonth,
                onTapYear: _onTapYear,
                onTapMonth: _onTapMonth,
              ),
            ),
            Expanded(
              child: LayoutBuilder(
                builder: (BuildContext context, BoxConstraints constraints) {
                  final double width = constraints.maxWidth;

                  // 隙間を除いた幅を、左6割・右4割に分ける
                  final double listsWidth = width - listGap;
                  // そこから、隙間と同じ幅だけ左リストを狭めて、右リストに回す
                  leftWidth = listsWidth * 0.6 - widthGivenToRight;
                  rightStart = leftWidth + listGap;

                  return Stack(
                    children: <Widget>[
                      // 左リストは、「linked: ○/○」と「hide linked」の段の下から始まる
                      Positioned(
                        left: 0,
                        // top: 0,
                        top: leftHeaderHeight,
                        bottom: 0,
                        width: leftWidth,
                        child: _leftList(leftList: leftList),
                      ),
                      // 右リストは、「rel」「date」ボタンの下から始まる
                      Positioned(
                        left: rightStart,
                        top: rightButtonAreaHeight,
                        bottom: 0,
                        right: 0,
                        // 右カードの件数は、外している取引も入れて数える
                        // child: _rightList(relIndexList: relIndexList, leftList: leftList),
                        child: _rightList(relIndexList: relIndexList, leftList: periodLeftList),
                      ),
                      Positioned.fill(
                        child: IgnorePointer(
                          child: ClipRect(
                            child: CustomPaint(
                              painter: LinkPainter(
                                // 線の色は、「rel」はピンク、「date」は水色
                                lineColor: ((rightListKind == RightListKind.date) ? dateColor : relColor).withValues(
                                  alpha: 0.5,
                                ),
                                leftController: leftController,
                                rightController: rightController,
                                // 「line disp」で消しているときは、線を引かない
                                // ただし、目のアイコンでカードを選んでいるときは、そのカードの線だけ引く
                                // 「line disp」がオフのときは、テーブルから入れた（投入済みの）線を消し、画面でタップして紐付けた線だけ出す
                                // links: (showLines || focusActive) ? visibleLinks : <int, int>{},
                                links: (showLines || focusActive) ? visibleLinks : onScreenVisibleLinks,
                                leftWidth: leftWidth,
                                // leftTop: 0,
                                leftTop: leftHeaderHeight,
                                rightTop: rightButtonAreaHeight,
                                rightStart: rightStart,
                                leftItemExtent: leftItemExtent,
                                // 右の赤丸の位置は、今表示している右リスト（rel／date）のカードの高さで計算する
                                rightItemExtent: (rightListKind == RightListKind.date)
                                    ? dateItemExtent
                                    : rightItemExtent,
                                dotInset: dotInset,
                              ),
                            ),
                          ),
                        ),
                      ),
                      // 絞り込みボタンは、左右のリストの上の段に移した
                      // Positioned(left: 0, top: 0, width: leftWidth, height: filterAreaHeight, child: _filterButtons()),
                      // 左リストの上の「linked: ○/○」と「hide linked」も線より上に置く
                      Positioned(
                        left: 0,
                        top: 0,
                        width: leftWidth,
                        height: leftHeaderHeight,
                        // child: _leftHeader(leftList: leftList),
                        child: _leftHeader(leftList: periodLeftList),
                      ),
                      // 「rel」「date」ボタンも線より上に置く
                      Positioned(
                        left: rightStart,
                        top: 0,
                        right: 0,
                        height: rightButtonAreaHeight,
                        child: _rightButtons(),
                      ),
                    ],
                  );
                },
              ),
            ),
            // 左右のリストの下のボタン（押したときの動きは、このあと作る）
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: <Widget>[
                  // ボタンの上の段（ヒット数）は、何も出ていないときも高さを取っておき、リストの長さが変わらないようにする
                  SizedBox(
                    height: 20,
                    child: Row(
                      children: <Widget>[
                        // 虫メガネで選んでいるときは、ボタンの左肩に、左リストで黄色になっている取引の数を出す
                        // （虫メガネは追加で何枚でも選べるので、選んだカードのどれかに当てはまる取引の数）
                        if (searchRelIndexSet.isNotEmpty &&
                            selectedYear != null &&
                            selectedMonth != null &&
                            rightListKind == RightListKind.relationalId)
                          Padding(
                            padding: const EdgeInsets.only(left: 8, bottom: 2),
                            child: Text(
                              'ヒット ${leftList.where(_isSearchHit).length}件',
                              style: const TextStyle(fontSize: 12, color: Colors.yellowAccent),
                            ),
                          ),
                      ],
                    ),
                  ),
                  // 押すと、API に渡すデータ（id|rel|date/...）をダイアログに出す（API はこのあと作る）
                  FilterButton(
                    // 送っている間は「投入中…」にする
                    // label: '投資信託紐付け投入',
                    label: inserting ? '投入中…' : '投資信託紐付け投入',
                    selected: false,
                    width: double.infinity,
                    height: 40,
                    onTap: () {
                      // 紐付けは年・月を決めてからしかしないので、年と月の両方を選んでいないときは投入させない
                      // （選ばずに押すと、全期間の取引をまとめて送ってしまうため）
                      if (selectedYear == null || selectedMonth == null) {
                        error_dialog(context: context, title: '投入できません。', content: '年と月を選んでから投入してください');
                        return;
                      }

                      // 「hide linked」で外している取引（紐付け済み）も投入する
                      // final List<String> rowList = _makeLinkInputRowList(list: leftList);
                      final List<String> rowList = _makeLinkInputRowList(list: periodLeftList);

                      // rel と date の両方が入っている取引が1件もないときは、エラーダイアログを出す
                      if (rowList.isEmpty) {
                        error_dialog(context: context, title: '投入できません。', content: '投入データがありません');
                        return;
                      }

                      // 前は、API に渡すデータをダイアログに出していた
                      // InvestDialog(
                      //   context: context,
                      //   widget: DealHistoryLinkInputAlert(linkData: rowList.join('/'), count: rowList.length),
                      // );
                      _insertInvestCostLink(rowList: rowList);
                    },
                  ),
                  Row(
                    children: <Widget>[
                      // 左のカードの「＋」で選んだ取引があるときは、ボタンの下の段の左側に、その受渡金額を足した額を出す
                      if (plusSet.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(left: 8, top: 2),
                          child: Text(
                            '＋ ${plusSet.fold<int>(0, (int sum, ToushiShintakuHistoryModel item) => sum + item.payPrice).toCurrency()}円（${plusSet.length}件）',
                            style: const TextStyle(fontSize: 12, color: amountColor),
                          ),
                        ),
                      // 足した金額の右の「クリア」：押すと、左のカードの「＋」の選択を全部外す
                      if (plusSet.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: FilterButton(
                            label: 'クリア',
                            selected: false,
                            width: 56,
                            height: 22,
                            onTap: () => setState(plusSet.clear),
                          ),
                        ),
                      const Spacer(),
                      // 年・月を選んでいるときは、ボタンの下の段の右側に、「date」の右リストの緑の数字（取得総額の増減）の合計を出す
                      if (selectedYear != null || selectedMonth != null)
                        Padding(
                          padding: const EdgeInsets.only(right: 8, top: 2),
                          child: Text(
                            // 左リストの受渡金額の合計は、取得総額の増え方と合わないので使わない
                            // '合計 ${leftList.fold<int>(0, (int sum, ToushiShintakuHistoryModel item) => sum + item.payPrice).toCurrency()}円',
                            '合計 ${_makeDateList().fold<int>(0, (int sum, CostChangeDateModel costChange) => sum + costChange.costDiff).toCurrency()}円',
                            style: const TextStyle(fontSize: 12, color: Colors.yellowAccent),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  ///
  Widget _leftList({required List<ToushiShintakuHistoryModel> leftList}) {
    final bool selecting = selectedRight != null;

    // 取引履歴の読み込み中
    if (toushiShintakuHistoryState.toushiShintakuHistoryList.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    // 絞り込みの結果が0件
    if (leftList.isEmpty) {
      return const Center(
        child: Text('該当なし', style: TextStyle(color: Colors.grey)),
      );
    }

    return ListView.builder(
      controller: leftController,
      itemExtent: leftItemExtent,
      itemCount: leftList.length,
      itemBuilder: (BuildContext context, int i) {
        final ToushiShintakuHistoryModel item = leftList[i];

        final int? linked = links[item];

        // 虫メガネで選んだカードと、ファンド名・注文金額・支払方法の全部が同じ取引か（どれか1つでも当てはまれば黄色。「rel」を表示していて、年と月の両方を選んでいるときだけ）
        final bool searchHit = _isSearchHit(item);

        // 紐付けが間違っているかもしれない取引か（枠を赤にする。虫メガネの黄色の方を優先する）
        final bool suspicious = _makeSuspiciousLinkMap().containsKey(item);

        return Stack(
          children: <Widget>[
            GestureDetector(
              // 長押しで、今表示している右リスト（「rel」「date」）の紐付けを外す
              onLongPress: () => setState(() {
                switch (rightListKind) {
                  case RightListKind.relationalId:
                    links.remove(item);
                    relLinkedOnScreen.remove(item);

                  case RightListKind.date:
                    dateLinks.remove(item);
                    dateLinkedOnScreen.remove(item);

                  case null:
                    break;
                }
              }),
              child: Container(
                margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 8),
                decoration: BoxDecoration(
                  // 今表示している右リスト（「rel」「date」）で紐付いているカードは、背景をうすい黄色にする（年と月の両方を選んでいるときだけ）
                  color:
                      (selectedYear != null &&
                          selectedMonth != null &&
                          ((rightListKind == RightListKind.date) ? dateLinks[item] != null : linked != null))
                      ? linkedCardColor
                      : const Color(0xFF1E1E1E),
                  // border: Border.all(color: searchHit ? Colors.yellowAccent : Colors.white70, width: 2),
                  border: Border.all(
                    color: searchHit ? Colors.yellowAccent : (suspicious ? Colors.redAccent : Colors.white70),
                    width: 2,
                  ),
                ),
                child: Row(
                  children: <Widget>[
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          const SizedBox(height: 8),
                          // 約定日（左）とテーブルの id（右）
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: <Widget>[
                              Text(item.contractDate, style: const TextStyle(fontSize: 12)),
                              Text(item.id.toString(), style: const TextStyle(fontSize: 12, color: Colors.grey)),
                            ],
                          ),
                          // ファンド名（いちばん大事なので、日付のすぐ下に太字で出す）
                          Text(
                            item.fundName,
                            style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold),
                            // 省略せずに折り返して全部出す（一番長いファンド名で4行）
                            maxLines: 4,
                            overflow: TextOverflow.ellipsis,
                          ),
                          // 取引の種類（ほとんど「積立購入」なので、口座区分に変えた）
                          // Text(
                          //   item.dealKind,
                          //   style: const TextStyle(fontSize: 10, color: Colors.grey),
                          //   overflow: TextOverflow.ellipsis,
                          // ),
                          // 口座区分
                          Text(
                            item.accountKind,
                            style: const TextStyle(fontSize: 10, color: accountKindColor),
                            overflow: TextOverflow.ellipsis,
                          ),
                          // 受渡金額
                          Text('${item.payPrice}円', style: const TextStyle(fontSize: 10, color: amountColor)),
                          // 支払方法
                          Text(
                            item.payMethod,
                            style: const TextStyle(fontSize: 10, color: payMethodColor),
                            overflow: TextOverflow.ellipsis,
                          ),
                          // 「rel」で紐付けたもの
                          LinkText(
                            label: 'rel',
                            value: (linked == null) ? null : relationalIdData[linked].relationalId.toString(),
                          ),
                          // 「date」で紐付けたもの
                          LinkText(label: 'date', value: dateLinks[item]),
                        ],
                      ),
                    ),
                    // 青丸は、年と月の両方を選んでいるときだけ出す（紐付けは年・月を決めてからしかしないため）
                    // 出さないときも、丸の場所はあけておく（中身の位置と、線の端の位置を変えないため）
                    Visibility(
                      visible: selectedYear != null && selectedMonth != null,
                      maintainSize: true,
                      maintainAnimation: true,
                      maintainState: true,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => _onTapBlue(item),
                        child: Padding(
                          // 指で押しやすいように、触れる範囲を丸より大きくする
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 14),
                          child: LinkDot(
                            color: const Color(0xFF5B9BD5),
                            borderColor: selecting ? Colors.green : const Color(0xFF1B2A38),
                            borderWidth: selecting ? 3 : 2,
                          ),
                        ),
                      ),
                    ),
                    // margin 8 + border 2 + この4 + 左右のpadding 6 + 半径10 = 30（dotInset）
                    const SizedBox(width: 4),
                  ],
                ),
              ),
            ),
            // 目の左の「＋」のアイコン：押すと、この取引の受渡金額を足す（投入ボタンの左下に合計が出る）。もう一度押すと引く
            // 年と月の両方を選んでいるときだけ出す
            if (selectedYear != null && selectedMonth != null)
              Positioned(
                // 目の右にヒット数を置いた分、左に寄せる
                // right: 52,
                right: 68,
                bottom: 4,
                child: CardIconButton(
                  icon: plusSet.contains(item) ? Icons.add_circle : Icons.add_circle_outline,
                  color: plusSet.contains(item) ? amountColor : Colors.white38,
                  onTap: () => setState(() {
                    if (plusSet.contains(item)) {
                      plusSet.remove(item);
                    } else {
                      plusSet.add(item);
                    }
                  }),
                ),
              ),
            // 左のカードの右下の目のアイコン：押すと、このカードとファンド名・注文金額・支払方法の全部が同じ rel のカードの枠を黄色にする
            // もう一度押すと元に戻す。追加で何枚でも選べる（「rel」を表示していて、年と月の両方を選んでいるときだけ出す）
            if (selectedYear != null && selectedMonth != null && rightListKind == RightListKind.relationalId)
              Positioned(
                // 目の右にヒット数を置いた分、左に寄せる
                // right: 6,
                right: 22,
                bottom: 4,
                child: CardIconButton(
                  icon: leftEyeSet.contains(item) ? Icons.visibility : Icons.visibility_outlined,
                  color: leftEyeSet.contains(item) ? Colors.yellowAccent : Colors.white38,
                  onTap: () {
                    setState(() {
                      // 択一：ほかのカードの目は外して、このカードだけにする。同じカードをもう一度押すと外す
                      if (leftEyeSet.contains(item)) {
                        leftEyeSet.remove(item);
                      } else {
                        leftEyeSet
                          ..clear()
                          ..add(item);
                      }
                    });

                    // 目を付けたとき、ヒット数が1なら、右リストをそのカードまで頭出しする
                    if (leftEyeSet.contains(item)) {
                      _scrollRightListToOnlyHit(item: item, leftList: leftList);
                    }
                  },
                ),
              ),
            // 目の右のヒット数：目を押しているときは、このカードとファンド名・注文金額・口座区分・支払方法の全部が同じ rel のカードの数。押していないときは 0
            if (selectedYear != null && selectedMonth != null && rightListKind == RightListKind.relationalId)
              Positioned(
                right: 14,
                bottom: 16,
                child: Text(
                  leftEyeSet.contains(item)
                      ? relationalIdData
                            .where(
                              (RelationalIdModel rel) =>
                                  item.fundName == rel.fundName &&
                                  item.orderPrice == rel.orderPrice &&
                                  // 左の目は、口座区分（「NISAつみたて投資枠」「特定」など）も同じものだけにする
                                  item.accountKind == rel.accountKind &&
                                  _isSamePayMethod(item.payMethod, rel.payMethod),
                            )
                            .length
                            .toString()
                      : '0',
                  style: TextStyle(
                    fontSize: 14,
                    color: leftEyeSet.contains(item) ? Colors.yellowAccent : Colors.white38,
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  /// 左のカードの目でヒットした rel のカードが1枚だけなら、右リストをそのカードが一番上に来るところまでスクロールする
  void _scrollRightListToOnlyHit({
    required ToushiShintakuHistoryModel item,
    required List<ToushiShintakuHistoryModel> leftList,
  }) {
    final List<int> hitRelIndexList = <int>[];
    for (int j = 0; j < relationalIdData.length; j++) {
      final RelationalIdModel rel = relationalIdData[j];
      if (item.fundName == rel.fundName &&
          item.orderPrice == rel.orderPrice &&
          // 左の目は、口座区分（「NISAつみたて投資枠」「特定」など）も同じものだけにする
          item.accountKind == rel.accountKind &&
          _isSamePayMethod(item.payMethod, rel.payMethod)) {
        hitRelIndexList.add(j);
      }
    }

    if (hitRelIndexList.length != 1 || !rightController.hasClients) {
      return;
    }

    // 今の右リストで上から何番目か（右リストに出ていなければ何もしない）
    final int position = _makeRelIndexList(leftList: leftList).indexOf(hitRelIndexList.first);
    if (position < 0) {
      return;
    }

    final double offset = (position * rightItemExtent).clamp(0, rightController.position.maxScrollExtent).toDouble();

    rightController.animateTo(offset, duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
  }

  /// 左のカードの目で選んだ取引のどれか1つと、ファンド名・注文金額・口座区分・支払方法の全部が同じ rel のカードか
  /// （「rel」を表示していて、年と月の両方を選んでいるときだけ）
  bool _isLeftEyeHit(RelationalIdModel rel) {
    return selectedYear != null &&
        selectedMonth != null &&
        rightListKind == RightListKind.relationalId &&
        leftEyeSet.any(
          (ToushiShintakuHistoryModel item) =>
              item.fundName == rel.fundName &&
              item.orderPrice == rel.orderPrice &&
              // 左の目は、口座区分（「NISAつみたて投資枠」「特定」など）も同じものだけにする
              item.accountKind == rel.accountKind &&
              _isSamePayMethod(item.payMethod, rel.payMethod),
        );
  }

  /// 虫メガネで選んだカード（追加で何枚でも選べる）のどれか1つと、ファンド名・注文金額・支払方法の全部が同じ取引か
  /// （「rel」を表示していて、年と月の両方を選んでいるときだけ）
  bool _isSearchHit(ToushiShintakuHistoryModel item) {
    return selectedYear != null &&
        selectedMonth != null &&
        rightListKind == RightListKind.relationalId &&
        searchRelIndexSet.any((int relIndex) {
          final RelationalIdModel rel = relationalIdData[relIndex];
          return item.fundName == rel.fundName &&
              item.orderPrice == rel.orderPrice &&
              _isSamePayMethod(item.payMethod, rel.payMethod);
        });
  }

  /// 虫メガネを押したとき
  void _onTapSearchRel(int relIndex) {
    setState(() {
      // 押すたびに追加・取り消し（選んでいるカードの虫メガネをもう一度押すと、そのカードだけ外す）
      if (searchRelIndexSet.contains(relIndex)) {
        searchRelIndexSet.remove(relIndex);
      } else {
        searchRelIndexSet.add(relIndex);
      }
    });
  }

  ///
  void _onTapRightListKind(RightListKind kind) {
    setState(() {
      rightListKind = kind;

      // 右リストの中身が変わるので、赤丸の選択は外す
      selectedRight = null;
    });

    if (rightController.hasClients) {
      rightController.jumpTo(0);
    }
  }

  /// 「投資信託紐付け投入」：紐付けを API（insertInvestCostLink）に送って、テーブルの relational_id・cost_change_date を書き換える
  /// 送ったあとは取引履歴を読み直し、紐付けをテーブルの値から作り直す（年・月の選択はそのまま）
  Future<void> _insertInvestCostLink({required List<String> rowList}) async {
    if (inserting) {
      return;
    }

    setState(() => inserting = true);

    try {
      await ref
          .read(httpClientProvider)
          .post(path: APIPath.insertInvestCostLink, body: <String, dynamic>{'data': rowList.join('/')});
    } catch (e) {
      if (mounted) {
        setState(() => inserting = false);
        error_dialog(context: context, title: '投入できませんでした。', content: e.toString());
      }
      return;
    }

    // 紐付けは取引データ（モデル）をキーに覚えているので、読み直すと古いキーが残ってしまう。先に全部空にする
    // （読み直した取引履歴が届くと、initState の listenManual で、テーブルの値から紐付けを作り直す）
    links.clear();
    dateLinks.clear();
    relLinkedOnScreen.clear();
    dateLinkedOnScreen.clear();
    leftEyeSet.clear();
    plusSet.clear();
    searchRelIndexSet.clear();
    focusedRelIndex = null;
    selectedRight = null;

    await toushiShintakuHistoryNotifier.getAllToushiShintakuHistoryData();

    // 読み直しに失敗したとき（取引履歴が変わらなかったとき）も、今の取引履歴から紐付けを戻しておく
    _setLinksFromTable(list: ref.read(toushiShintakuHistoryProvider).toushiShintakuHistoryList);

    if (!mounted) {
      return;
    }

    setState(() => inserting = false);

    NavigationService.scaffoldMessengerKey.currentState?.showSnackBar(
      SnackBar(content: Text('${rowList.length}件を投入しました')),
    );
  }

  /// 「投資信託紐付け投入」で API に渡すデータを、左リストから作る（1件が「id|rel|date」）
  /// rel（relational_id）と date（cost_change_date）の両方が入っている取引だけにする
  List<String> _makeLinkInputRowList({required List<ToushiShintakuHistoryModel> list}) {
    final List<String> rowList = <String>[];

    for (final ToushiShintakuHistoryModel item in list) {
      final int? relIndex = links[item];
      final String? date = dateLinks[item];

      if (relIndex == null || date == null) {
        continue;
      }

      rowList.add('${item.id}|${relationalIdData[relIndex].relationalId}|$date');
    }

    return rowList;
  }

  /// 今表示している右リスト（rel／date）で、紐付け済みの取引か（左のカードの背景がうすい黄色になるもの）
  bool _isLinkedNow(ToushiShintakuHistoryModel item) {
    return (rightListKind == RightListKind.date) ? dateLinks[item] != null : links[item] != null;
  }

  /// 左リストの上の「linked: ○/○」（年と月の両方を選んでいるときだけ、背景がうすい黄色のカードの数／その年・月の全部の数）と「hide linked」ボタン
  Widget _leftHeader({required List<ToushiShintakuHistoryModel> leftList}) {
    // final int yellowCount = leftList
    //     .where(
    //       (ToushiShintakuHistoryModel item) =>
    //           (rightListKind == RightListKind.date) ? dateLinks[item] != null : links[item] != null,
    //     )
    //     .length;
    final int yellowCount = leftList.where(_isLinkedNow).length;

    // 紐付けが間違っているかもしれない取引（年・月の絞り込みに関係なく、取引履歴の全部から探す）
    final Map<ToushiShintakuHistoryModel, ({int majorRelationalId, int majorCount})> suspiciousLinkMap =
        _makeSuspiciousLinkMap();

    return Container(
      color: Theme.of(context).scaffoldBackgroundColor,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      alignment: Alignment.topLeft,
      // child: (selectedYear != null && selectedMonth != null)
      //     ? Text(
      //         'yellow: $yellowCount/${leftList.length}',
      //         style: const TextStyle(fontSize: 12, color: Colors.yellowAccent),
      //       )
      //     : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SizedBox(
            height: 22,
            child: Row(
              children: <Widget>[
                if (selectedYear != null && selectedMonth != null)
                  Text(
                    // 'yellow: $yellowCount/${leftList.length}',
                    'linked: $yellowCount/${leftList.length}',
                    style: const TextStyle(fontSize: 12, color: Colors.yellowAccent),
                  ),
                const Spacer(),
                // 間違っているかもしれない紐付けがあるときだけ出す。押すと一覧のダイアログ
                if (suspiciousLinkMap.isNotEmpty)
                  GestureDetector(
                    onTap: () => InvestDialog(
                      context: context,
                      widget: SuspiciousLinkAlert(
                        rowList: _makeSuspiciousLinkRowList(suspiciousLinkMap: suspiciousLinkMap),
                      ),
                    ),
                    child: Text(
                      'check: ${suspiciousLinkMap.length}',
                      style: const TextStyle(fontSize: 12, color: Colors.redAccent, fontWeight: FontWeight.bold),
                    ),
                  ),
              ],
            ),
          ),
          // 紐付け済みの取引を左リストから外す／元に戻すボタン（年と月の両方を選んでいるときだけ出す）
          // 文字は「押すとどうなるか」にする（外していないときは hide linked、外しているときは show linked）
          if (selectedYear != null && selectedMonth != null)
            FilterButton(
              label: hideLinked ? 'show linked' : 'hide linked',
              selected: hideLinked,
              width: 120,
              // onTap: () => setState(() => hideLinked = !hideLinked),
              onTap: () {
                // 全部紐付け済みのときに隠すと、左リストに何も出なくなるので、隠さずにエラーダイアログを出す
                if (!hideLinked && leftList.isNotEmpty && yellowCount == leftList.length) {
                  error_dialog(context: context, title: '隠せません。', content: 'この月の取引は、すべて紐付け済みです');
                  return;
                }

                setState(() => hideLinked = !hideLinked);
              },
            ),
        ],
      ),
    );
  }

  /// 紐付けが間違っているかもしれない取引を探す
  /// 同じファンド名・口座区分の取引は同じ rel のはずなので、その中で一番多い rel と違う rel が付いている取引を拾う
  /// （一番多い rel が2つ以上あって決められないときは、その組の取引を全部拾う）
  /// 値は、その組で一番多い rel と件数
  Map<ToushiShintakuHistoryModel, ({int majorRelationalId, int majorCount})> _makeSuspiciousLinkMap() {
    // ファンド名・口座区分ごとに、rel ごとの件数を数える
    final Map<String, Map<int, int>> countMap = <String, Map<int, int>>{};
    links.forEach((ToushiShintakuHistoryModel item, int relIndex) {
      final String key = '${item.fundName}|${item.accountKind}';
      final int relationalId = relationalIdData[relIndex].relationalId;
      final Map<int, int> relCountMap = countMap.putIfAbsent(key, () => <int, int>{});
      relCountMap[relationalId] = (relCountMap[relationalId] ?? 0) + 1;
    });

    final Map<ToushiShintakuHistoryModel, ({int majorRelationalId, int majorCount})> result =
        <ToushiShintakuHistoryModel, ({int majorRelationalId, int majorCount})>{};

    links.forEach((ToushiShintakuHistoryModel item, int relIndex) {
      final Map<int, int> relCountMap = countMap['${item.fundName}|${item.accountKind}']!;
      if (relCountMap.length < 2) {
        return;
      }

      final int maxCount = relCountMap.values.reduce((int a, int b) => (a > b) ? a : b);
      final List<int> majorRelationalIdList = relCountMap.keys.where((int id) => relCountMap[id] == maxCount).toList();
      final int relationalId = relationalIdData[relIndex].relationalId;

      if (majorRelationalIdList.length >= 2 || relationalId != majorRelationalIdList.first) {
        result[item] = (majorRelationalId: majorRelationalIdList.first, majorCount: maxCount);
      }
    });

    return result;
  }

  /// 「check: ○」のダイアログに出す1件ずつの説明（注文日の新しい順）
  List<String> _makeSuspiciousLinkRowList({
    required Map<ToushiShintakuHistoryModel, ({int majorRelationalId, int majorCount})> suspiciousLinkMap,
  }) {
    final List<ToushiShintakuHistoryModel> itemList = suspiciousLinkMap.keys.toList()
      ..sort((ToushiShintakuHistoryModel a, ToushiShintakuHistoryModel b) => b.orderDate.compareTo(a.orderDate));

    return itemList.map((ToushiShintakuHistoryModel item) {
      final int relationalId = relationalIdData[links[item]!].relationalId;
      final ({int majorRelationalId, int majorCount}) major = suspiciousLinkMap[item]!;

      return 'id ${item.id}　注文日 ${item.orderDate}\n'
          '${item.fundName}\n'
          '${item.accountKind}　${item.orderPrice.toCurrency()}円　${item.payMethod}\n'
          '今の rel：$relationalId　→　同じファンド名・口座区分で多いのは rel ${major.majorRelationalId}（${major.majorCount}件）';
    }).toList();
  }

  /// 右リストの上の「rel」「date」ボタン
  Widget _rightButtons() {
    return Container(
      color: Theme.of(context).scaffoldBackgroundColor,
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              FilterButton(
                label: 'rel',
                color: relColor,
                selected: rightListKind == RightListKind.relationalId,
                onTap: () => _onTapRightListKind(RightListKind.relationalId),
              ),
              FilterButton(
                label: 'date',
                color: dateColor,
                selected: rightListKind == RightListKind.date,
                onTap: () => _onTapRightListKind(RightListKind.date),
              ),
            ],
          ),

          const SizedBox(height: 8),
          // 押すたびに、線の表示・非表示を切り替える（表示しているときは黄色）
          // 投入済みの線は年と月の両方を選んでいるときだけ出るので、そのときだけボタンを出す（場所の高さはそのまま）
          if (selectedYear != null && selectedMonth != null)
            FilterButton(
              // 押すとどうなるかを出す：線を出しているときは「line hide」（押すと隠す）、消しているときは「line disp」（押すと出す）
              // label: 'line disp',
              label: showLines ? 'line hide' : 'line disp',
              selected: showLines,
              width: 138,
              onTap: () => setState(() => showLines = !showLines),
            ),
        ],
      ),
    );
  }

  /// 「rel」の右リストに出すもの（relational_id_data.dart の何番目か）
  /// 年・月を選んでいるときは、その期間の終わりまでに一度でも買ったことのある銘柄を全部出す
  /// （例：2025-04 を選んでいるときは、2026-09 に初めて買った 128 は出さない）
  /// 初めて買った日は、テーブルの relational_id で数える。relational_id がまだ入っていない取引は、ファンド名と口座区分で拾う
  List<int> _makeRelIndexList({required List<ToushiShintakuHistoryModel> leftList}) {
    final List<int> result = <int>[];

    // 期間の終わり（この文字列より大きい注文日は「期間より後」）
    String periodEnd = '';
    if (selectedYear != null && selectedMonth != null) {
      periodEnd = '$selectedYear-${selectedMonth.toString().padLeft(2, '0')}';
    } else if (selectedYear != null) {
      periodEnd = selectedYear.toString();
    }

    // カードごとの、前回買った日（買うのを止めた積み立て方を出さないために使う）
    final Map<String, String> lastOrderDateMap = _makeLastOrderDateMap();

    for (int j = 0; j < relationalIdData.length; j++) {
      final RelationalIdModel rel = relationalIdData[j];

      // 年を選んでいないとき（何も選んでいない・月だけ）は、全部出す
      if (periodEnd == '') {
        result.add(j);
        continue;
      }

      // 年を選んでいるときは、買うのを止めた rel（前は斜線を引いていたカード）は出さない
      // ただし、その期間にまた買っているもの（例：114 は 2024-07 のあと 2026-01 から買い始めた）は出す
      if (_isStoppedRel(lastOrderDate: lastOrderDateMap[_relCardKey(rel)]) && !_isBoughtInPeriod(rel: rel)) {
        continue;
      }

      // 期間の終わりまでに、この銘柄を一度でも買っているか
      final bool boughtBefore = toushiShintakuHistoryState.toushiShintakuHistoryList.any(
        (ToushiShintakuHistoryModel item) =>
            _isCardItem(item: item, rel: rel) &&
            item.orderDate.length >= periodEnd.length &&
            item.orderDate.substring(0, periodEnd.length).compareTo(periodEnd) <= 0,
      );

      if (boughtBefore) {
        result.add(j);
      }
    }

    return result;
  }

  // 前の作り方：その年・月に買ったものだけを出していた（「それまでに一度でも買ったもの」が正しかった）
  // /// 「rel」の右リストに出すもの（relational_id_data.dart の何番目か）
  // /// 年・月を選んでいるときは、その年・月の左リストの取引に出てくるものだけにする
  // /// （テーブルの relational_id が同じもの、またはファンド名と口座区分が同じもの。
  // ///   relational_id がまだ入っていない取引も、ファンド名と口座区分で拾えるようにする）
  // List<int> _makeRelIndexList({required List<ToushiShintakuHistoryModel> leftList}) {
  //   final List<int> result = <int>[];

  //   for (int j = 0; j < relationalIdData.length; j++) {
  //     final RelationalIdModel rel = relationalIdData[j];

  //     if (selectedYear == null && selectedMonth == null) {
  //       result.add(j);
  //       continue;
  //     }

  //     final bool bought = leftList.any(
  //       (ToushiShintakuHistoryModel item) =>
  //           item.relationalId == rel.relationalId ||
  //           (item.fundName == rel.fundName && item.accountKind == rel.accountKind),
  //     );

  //     if (bought) {
  //       result.add(j);
  //     }
  //   }

  //   return result;
  // }

  ///
  Widget _rightList({required List<int> relIndexList, required List<ToushiShintakuHistoryModel> leftList}) {
    switch (rightListKind) {
      case RightListKind.relationalId:
        return _rightRelationalIdList(relIndexList: relIndexList, leftList: leftList);

      case RightListKind.date:
        return _rightCostChangeDateList();

      case null:
        return const SizedBox.shrink();
    }
  }

  /// 「date」が押されたときの右リスト（取得総額が前の日から変わった日。lifetime の棒グラフの緑色の数字の日）
  Widget _rightCostChangeDateList() {
    final List<CostChangeDateModel> costChangeDateList = _makeDateList();

    // 投資信託のデータの読み込み中
    if (toushiShintakuState.toushiShintakuList.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    return ListView.builder(
      controller: rightController,
      itemExtent: dateItemExtent,
      itemCount: costChangeDateList.length,
      itemBuilder: (BuildContext context, int j) {
        final CostChangeDateModel costChange = costChangeDateList[j];

        final int count = dateLinks.values.where((String v) => v == costChange.date).length;
        final bool selected = selectedRight == j;

        return CostChangeDateCard(
          costChange: costChange,
          count: count,
          selected: selected,
          showLinkedColor: selectedYear != null && selectedMonth != null,
          linkedCardColor: linkedCardColor,
          onTapRed: () => _onTapRed(j),
          showDot: selectedYear != null && selectedMonth != null,
        );
      },
    );
  }

  /// 「rel」が押されたときの右リスト（relational_id_data.dart のデータ）
  /// rel を買うのを止めたか（最後に買った日が、基準の日の stoppedMonths か月より前か）
  /// 基準の日：年と月を選んでいればその月の1日、年だけならその年の1月1日
  /// 年を選んでいないとき（全期間を出しているとき）は、どの時点で見るかが決まらないので、止めたことにしない
  /// 一度も買っていない（最後に買った日が無い）ものは止めたことにしない
  bool _isStoppedRel({required String? lastOrderDate}) {
    if (selectedYear == null) {
      return false;
    }

    if (lastOrderDate == null || lastOrderDate.length < 10) {
      return false;
    }

    // final DateTime baseDate = (selectedYear != null)
    //     ? DateTime(selectedYear!, selectedMonth ?? 1)
    //     : DateTime.now();
    final DateTime baseDate = DateTime(selectedYear!, selectedMonth ?? 1);

    final DateTime limitDate = DateTime(baseDate.year, baseDate.month - stoppedMonths, baseDate.day);

    final DateTime? lastDate = DateTime.tryParse(lastOrderDate.substring(0, 10));
    if (lastDate == null) {
      return false;
    }

    return lastDate.isBefore(limitDate);
  }

  /// 選んでいる期間（年と月なら その月、年だけなら その年）に、このカードの積み立て方で買っているか
  /// relational_id がまだ入っていない取引は、ファンド名・口座区分・注文金額・支払方法が同じなら買ったとみなす
  bool _isBoughtInPeriod({required RelationalIdModel rel}) {
    if (selectedYear == null) {
      return false;
    }

    final String period = (selectedMonth != null)
        ? '$selectedYear-${selectedMonth.toString().padLeft(2, '0')}'
        : selectedYear.toString();

    return toushiShintakuHistoryState.toushiShintakuHistoryList.any(
      (ToushiShintakuHistoryModel item) => _isCardItem(item: item, rel: rel) && item.orderDate.startsWith(period),
    );
  }

  /// カード（relational_id × 注文金額 × 支払方法）ごとの、いちばん新しい注文日（テーブルの relational_id で数える）
  /// 年・月を選んでいるときは、その期間より前の取引の中で、いちばん新しい注文日（＝前回買った日）にする
  Map<String, String> _makeLastOrderDateMap() {
    String periodStart = '';
    if (selectedYear != null && selectedMonth != null) {
      periodStart = '$selectedYear-${selectedMonth.toString().padLeft(2, '0')}';
    } else if (selectedYear != null) {
      periodStart = selectedYear.toString();
    }

    final Map<String, String> lastOrderDateMap = <String, String>{};
    for (final ToushiShintakuHistoryModel item in toushiShintakuHistoryState.toushiShintakuHistoryList) {
      if (item.relationalId == 0) {
        continue;
      }

      // 期間の始まりより前の取引だけを見る（月だけを選んでいるときは、全期間で見る）
      if (periodStart != '' && item.orderDate.compareTo(periodStart) >= 0) {
        continue;
      }

      final String key = _cardKey(
        relationalId: item.relationalId,
        orderPrice: item.orderPrice,
        payMethod: item.payMethod,
      );

      final String? lastDate = lastOrderDateMap[key];
      if (lastDate == null || item.orderDate.compareTo(lastDate) > 0) {
        lastOrderDateMap[key] = item.orderDate;
      }
    }

    return lastOrderDateMap;
  }

  ///
  Widget _rightRelationalIdList({required List<int> relIndexList, required List<ToushiShintakuHistoryModel> leftList}) {
    // 年・月を選んでいるときは、件数を、今の左リスト（その年・月の取引）の中で紐付いている数にする
    final bool yearOrMonthSelected = selectedYear != null || selectedMonth != null;
    final Map<int, int> countInLeftList = <int, int>{};
    for (final ToushiShintakuHistoryModel item in leftList) {
      final int? relIndex = links[item];
      if (relIndex != null) {
        countInLeftList[relIndex] = (countInLeftList[relIndex] ?? 0) + 1;
      }
    }

    // relational_id ごとの、いちばん新しい注文日（右リストに出すものを決めるときにも使うので、別の関数にした）
    final Map<String, String> lastOrderDateMap = _makeLastOrderDateMap();

    return ListView.builder(
      controller: rightController,
      itemExtent: rightItemExtent,
      itemCount: relIndexList.length,
      itemBuilder: (BuildContext context, int position) {
        // j は relational_id_data.dart の何番目か（紐付け・赤丸の選択はこの番号で覚えている）
        final int j = relIndexList[position];

        final RelationalIdModel rel = relationalIdData[j];

        // final int count = links.values.where((int v) => v == j).length;
        final int count = yearOrMonthSelected
            ? (countInLeftList[j] ?? 0)
            : links.values.where((int v) => v == j).length;
        final bool selected = selectedRight == j;

        return Stack(
          children: <Widget>[
            Container(
              margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 8),
              decoration: BoxDecoration(
                // 紐付いている取引があるカードは、背景をうすい黄色にする
                color: selected
                    ? const Color(0xFF4A1A1A)
                    : ((selectedYear != null && selectedMonth != null && count > 0)
                          ? linkedCardColor
                          : const Color(0xFF1E1E1E)),
                // 赤丸で選んでいるときは赤、左のカードの目で選んだ取引に当てはまるカードは黄色
                // border: Border.all(color: selected ? Colors.red : Colors.white70, width: 2),
                border: Border.all(
                  color: selected
                      ? Colors.red
                      : _isLeftEyeHit(rel)
                      ? Colors.yellowAccent
                      : Colors.white70,
                  width: 2,
                ),
              ),
              child: Row(
                children: <Widget>[
                  // margin 8 + border 2 + この4 + 左右のpadding 6 + 半径10 = 30（dotInset）
                  const SizedBox(width: 4),
                  // 赤丸は、年と月の両方を選んでいるときだけ出す（紐付けは年・月を決めてからしかしないため）
                  // 出さないときも、丸の場所はあけておく（中身の位置と、線の端の位置を変えないため）
                  Visibility(
                    visible: selectedYear != null && selectedMonth != null,
                    maintainSize: true,
                    maintainAnimation: true,
                    maintainState: true,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => _onTapRed(j),
                      child: const Padding(
                        // 指で押しやすいように、触れる範囲を丸より大きくする
                        padding: EdgeInsets.symmetric(horizontal: 6, vertical: 14),
                        child: LinkDot(color: Color(0xFFE8352B)),
                      ),
                    ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        const SizedBox(height: 8),
                        // relational_id
                        Text(rel.relationalId.toString(), style: const TextStyle(fontSize: 11)),
                        // この relational_id のいちばん新しい注文日（年・月を選んでいるときは、その期間より前の最後の注文日）
                        Text(
                          '最終：${lastOrderDateMap[_relCardKey(rel)] ?? 'なし'}',
                          style: const TextStyle(fontSize: 10, color: Colors.grey),
                        ),
                        // ファンド名（いちばん大事なので、relational_id のすぐ下に太字で出す）
                        Text(
                          rel.fundName,
                          style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold),
                          // 省略せずに折り返して全部出す（一番長いファンド名で4行）
                          maxLines: 4,
                          overflow: TextOverflow.ellipsis,
                        ),
                        // 口座区分
                        Text(
                          rel.accountKind,
                          style: const TextStyle(fontSize: 10, color: accountKindColor),
                          overflow: TextOverflow.ellipsis,
                        ),
                        // 注文金額
                        Text('${rel.orderPrice}円', style: const TextStyle(fontSize: 10, color: amountColor)),
                        // 支払方法
                        Text(
                          rel.payMethod,
                          style: const TextStyle(fontSize: 10, color: payMethodColor),
                          overflow: TextOverflow.ellipsis,
                        ),
                        // 紐付いている件数
                        Text('$count件', style: const TextStyle(fontSize: 10, color: Colors.grey)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            // 右下の目のアイコン：押すと、このカード以外の線を消す。もう一度押すと元に戻す
            // 押しやすいように、カードの右と下の端から少し離す
            // 年と月の両方を選んでいるとき（投入済みの線が出るとき）だけ出す
            // 右下のリストのアイコン：年・月をどちらも選んでいないときだけ出す。押すと、この rel の購入履歴をダイアログで出す
            if (selectedYear == null && selectedMonth == null)
              Positioned(
                right: 6,
                bottom: 4,
                child: CardIconButton(
                  icon: Icons.list,
                  // ダイアログを開いている間は黄色にして、押されているのが分かるようにする
                  // color: Colors.white70,
                  color: (historyRelIndex == j) ? Colors.yellowAccent : Colors.white70,
                  onTap: () async {
                    setState(() => historyRelIndex = j);

                    await InvestDialog(
                      context: context,
                      widget: RelPurchaseHistoryAlert(
                        rel: rel,
                        // 画面で紐付けを変えたものも入るように、テーブルの relational_id ではなく今の紐付け（links）で集める
                        itemList: links.entries
                            .where((MapEntry<ToushiShintakuHistoryModel, int> e) => e.value == j)
                            .map((MapEntry<ToushiShintakuHistoryModel, int> e) => e.key)
                            .toList(),
                        dateLinkMap: dateLinks,
                        // この rel の保有データと、保有データ全体のいちばん古い日（開始日・終了日・それ以前を出すため）
                        holdingList:
                            toushiShintakuState.toushiShintakuRelationalMap[rel.relationalId] ??
                            <ToushiShintakuModel>[],
                        recordStartDate: _holdingRecordStartDate(),
                        hasSpotPurchase: toushiShintakuHistoryState.spotRelationalIdSet.contains(rel.relationalId),
                        spotItemList: toushiShintakuHistoryState.spotItemMap[rel.relationalId] ??
                            <ToushiShintakuHistoryModel>[],
                        monthlyItemList: toushiShintakuHistoryState.toushiShintakuHistoryList
                            .where((ToushiShintakuHistoryModel item) => item.relationalId == rel.relationalId)
                            .toList(),
                      ),
                    );

                    // ダイアログを閉じたら、元の色に戻す
                    if (mounted) {
                      setState(() => historyRelIndex = null);
                    }
                  },
                ),
              ),
            if (selectedYear != null && selectedMonth != null) ...<Widget>[
              // 目の左の虫メガネのアイコン：押すと、このカードとファンド名・注文金額・支払方法の全部が同じ取引を左リストから探して、枠を黄色にする。もう一度押すと元に戻す
              Positioned(
                right: 52,
                bottom: 4,
                child: CardIconButton(
                  icon: Icons.search,
                  color: searchRelIndexSet.contains(j) ? Colors.yellowAccent : Colors.white38,
                  onTap: () => _onTapSearchRel(j),
                ),
              ),
              Positioned(
                // アイコンのまわりの押せる範囲（padding 12）を広げた分、位置を外側に寄せて、見た目の位置は前とほぼ同じにする
                right: 6,
                bottom: 4,
                child: CardIconButton(
                  icon: (focusedRelIndex == j) ? Icons.visibility : Icons.visibility_outlined,
                  color: (focusedRelIndex == j) ? relColor : Colors.white38,
                  onTap: () => setState(() => focusedRelIndex = (focusedRelIndex == j) ? null : j),
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}
