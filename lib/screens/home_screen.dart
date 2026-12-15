import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../const/relational_id_data.dart';

// 絞り込んだ一覧から日付を取るようにしたので、今は使っていない
// import '../controllers/_get_data/toushi_shintaku/toushi_shintaku.dart';
import '../controllers/_get_data/toushi_shintaku_history/toushi_shintaku_history.dart';
import '../controllers/controllers_mixin.dart';
import '../enums/right_list_kind.dart';
import '../extensions/extensions.dart';
import '../main.dart';
import '../models/cost_change_date_model.dart';
import '../models/relational_id_model.dart';
import '../models/toushi_shintaku_history_model.dart';
import '../utility/utility.dart';
import 'parts/filter_button.dart';
import 'parts/link_painter.dart';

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

  /// 丸の半径
  static const double dotRadius = 10;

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

  /// 左リストの上の「yellow: ○/○」の段の高さ
  static const double leftHeaderHeight = 24;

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

  /// 右リストに表示しているもの（null はまだどちらも押していない）
  RightListKind? rightListKind = RightListKind.relationalId;

  /// 線を表示するか（「line disp」ボタンで切り替える）
  bool showLines = true;

  /// 右カードの目のアイコンで選んだカード（このカードの線だけを引く。null は全部引く）
  /// 「rel」は relational_id_data.dart の何番目か、「date」は日付
  int? focusedRelIndex;
  String? focusedDate;

  /// 右カードの虫メガネで選んだカード（relational_id_data.dart の何番目か）。いくつでも追加で選べる
  /// 左リストで、選んだカードのどれかとファンド名・注文金額・支払方法の全部が同じ取引の枠を黄色にする
  final Set<int> searchRelIndexSet = <int>{};

  /// 左のカードの目で選んだ取引（追加で何枚でも選べる）。右の rel のカードで、ファンド名・注文金額・支払方法が全部同じものの枠を黄色にする
  final Set<ToushiShintakuHistoryModel> leftEyeSet = <ToushiShintakuHistoryModel>{};

  /// 左のカードの「＋」で選んだ取引（受渡金額を足していく）
  final Set<ToushiShintakuHistoryModel> plusSet = <ToushiShintakuHistoryModel>{};

  /// 「重複」ボタンで選んだ組（ファンド名）。右リストで同じ組のカードの枠を黄色にする。null は選んでいない
  String? highlightedDuplicateFundName;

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
      _setLinksFromTable(list: next.toushiShintakuHistoryList);
    }, fireImmediately: true);
  }

  /// テーブルに入っている紐付けを、links（rel）・dateLinks（date）に入れる
  /// （画面で紐付けを変えたものは上書きしない）
  void _setLinksFromTable({required List<ToushiShintakuHistoryModel> list}) {
    for (final ToushiShintakuHistoryModel item in list) {
      // rel：relational_id が rel のデータ（relational_id_data.dart）にあるときだけ
      if (item.relationalId != 0) {
        final int relIndex = relationalIdData.indexWhere(
          (RelationalIdModel rel) => rel.relationalId == item.relationalId,
        );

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
    final List<ToushiShintakuHistoryModel> leftList = _makeLeftList();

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
    final bool focusActive =
        yearAndMonthSelected &&
        ((rightListKind == RightListKind.relationalId && focusedRelIndex != null) ||
            (rightListKind == RightListKind.date && focusedDate != null));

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
          final String? linkedDate = drawDate ? dateLinks[leftList[i]] : null;
          // 目のアイコンで1つのカードを選んでいるときは、そのカードの線だけ引く（目が出ている、年と月の両方を選んでいるときだけ）
          final String? date = (yearAndMonthSelected && focusedDate != null && linkedDate != focusedDate)
              ? null
              : linkedDate;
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
        title: const Text('投資信託リレーショナルリンク'),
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
            SizedBox(height: filterAreaHeight, child: _filterButtons()),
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
                      // 左リストは、「yellow: ○/○」の段の下から始まる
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
                        child: _rightList(relIndexList: relIndexList, leftList: leftList),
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
                                rightItemExtent: rightItemExtent,
                                dotInset: dotInset,
                              ),
                            ),
                          ),
                        ),
                      ),
                      // 絞り込みボタンは、左右のリストの上の段に移した
                      // Positioned(left: 0, top: 0, width: leftWidth, height: filterAreaHeight, child: _filterButtons()),
                      // 左リストの上の「yellow: ○/○」も線より上に置く
                      Positioned(
                        left: 0,
                        top: 0,
                        width: leftWidth,
                        height: leftHeaderHeight,
                        child: _leftHeader(leftList: leftList),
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
                  // ボタンの上の段（ヒット数・重複数）は、何も出ていないときも高さを取っておき、リストの長さが変わらないようにする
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
                        const Spacer(),
                        // 「重複」ボタンを押しているときは、ボタンの右上に、その組（同じファンド名）が rel のデータに何件あるかを出す
                        // （例：eMAXIS Slim 米国株式(S&P500) なら 106・110・114 の3件）
                        if (rightListKind == RightListKind.relationalId && highlightedDuplicateFundName != null)
                          Padding(
                            padding: const EdgeInsets.only(right: 8, bottom: 2),
                            child: Text(
                              '重複 ${relationalIdData.where((RelationalIdModel rel) => rel.fundName == highlightedDuplicateFundName).length}件',
                              style: const TextStyle(fontSize: 12, color: Colors.orangeAccent),
                            ),
                          ),
                      ],
                    ),
                  ),
                  FilterButton(label: '投資信託紐付け投入', selected: false, width: double.infinity, height: 40, onTap: () {}),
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

  /// 年（1段目）と月（2段目）の絞り込みボタン
  Widget _filterButtons() {
    final int thisYear = DateTime.now().year;

    return Container(
      color: Theme.of(context).scaffoldBackgroundColor,
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Column(
        // 年の段はボタンが少なく真ん中に寄ってしまうので、左寄せにする
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          // ボタンを横長にすると左リストの幅に収まらないので、横にスクロールできるようにする
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            // 上下にも余白を取り、選んだボタンの光が切れないようにする
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
            child: Row(
              children: <Widget>[
                // 2021年の取引は「777」で表示しないので、2022年から
                // for (int year = 2021; year <= thisYear; year++)
                for (int year = 2022; year <= thisYear; year++)
                  FilterButton(label: year.toString(), selected: selectedYear == year, onTap: () => _onTapYear(year)),
              ],
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            // 上下にも余白を取り、選んだボタンの光が切れないようにする
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
            child: Row(
              children: <Widget>[
                for (int month = 1; month <= 12; month++)
                  FilterButton(
                    label: month.toString().padLeft(2, '0'),
                    selected: selectedMonth == month,
                    onTap: () => _onTapMonth(month),
                  ),
              ],
            ),
          ),
        ],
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
                  border: Border.all(color: searchHit ? Colors.yellowAccent : Colors.white70, width: 2),
                ),
                child: Row(
                  children: <Widget>[
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          const SizedBox(height: 8),
                          // 約定日
                          Text(item.contractDate, style: const TextStyle(fontSize: 12)),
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
                          _linkText(
                            label: 'rel',
                            value: (linked == null) ? null : relationalIdData[linked].relationalId.toString(),
                          ),
                          // 「date」で紐付けたもの
                          _linkText(label: 'date', value: dateLinks[item]),
                        ],
                      ),
                    ),
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => _onTapBlue(item),
                      child: Padding(
                        // 指で押しやすいように、触れる範囲を丸より大きくする
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 14),
                        child: _dot(
                          const Color(0xFF5B9BD5),
                          borderColor: selecting ? Colors.green : const Color(0xFF1B2A38),
                          borderWidth: selecting ? 3 : 2,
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
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => setState(() {
                    if (plusSet.contains(item)) {
                      plusSet.remove(item);
                    } else {
                      plusSet.add(item);
                    }
                  }),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Icon(
                      plusSet.contains(item) ? Icons.add_circle : Icons.add_circle_outline,
                      size: 22,
                      color: plusSet.contains(item) ? amountColor : Colors.white38,
                    ),
                  ),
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
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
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
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Icon(
                      leftEyeSet.contains(item) ? Icons.visibility : Icons.visibility_outlined,
                      size: 22,
                      color: leftEyeSet.contains(item) ? Colors.yellowAccent : Colors.white38,
                    ),
                  ),
                ),
              ),
            // 目の右のヒット数：目を押しているときは、このカードとファンド名・注文金額・支払方法の全部が同じ rel のカードの数。押していないときは 0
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
                                  item.payMethod == rel.payMethod,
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

  // 今は使っていない（ボタンの右上には、押した「重複」の組の件数を出すことにしたため）
  // /// rel のデータ（relational_id_data.dart）の中で、同じファンド名が2件以上あるファンド名（右のカードに「重複」が付くもの）
  // Set<String> _duplicateFundNameSet() {
  //   final Map<String, int> countMap = <String, int>{};
  //   for (final RelationalIdModel rel in relationalIdData) {
  //     countMap[rel.fundName] = (countMap[rel.fundName] ?? 0) + 1;
  //   }

  //   return countMap.entries.where((MapEntry<String, int> e) => e.value >= 2).map((MapEntry<String, int> e) => e.key).toSet();
  // }

  /// 左のカードの目でヒットした rel のカードが1枚だけなら、右リストをそのカードが一番上に来るところまでスクロールする
  void _scrollRightListToOnlyHit({
    required ToushiShintakuHistoryModel item,
    required List<ToushiShintakuHistoryModel> leftList,
  }) {
    final List<int> hitRelIndexList = <int>[];
    for (int j = 0; j < relationalIdData.length; j++) {
      final RelationalIdModel rel = relationalIdData[j];
      if (item.fundName == rel.fundName && item.orderPrice == rel.orderPrice && item.payMethod == rel.payMethod) {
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

  /// 左のカードの目で選んだ取引のどれか1つと、ファンド名・注文金額・支払方法の全部が同じ rel のカードか
  /// （「rel」を表示していて、年と月の両方を選んでいるときだけ）
  bool _isLeftEyeHit(RelationalIdModel rel) {
    return selectedYear != null &&
        selectedMonth != null &&
        rightListKind == RightListKind.relationalId &&
        leftEyeSet.any(
          (ToushiShintakuHistoryModel item) =>
              item.fundName == rel.fundName && item.orderPrice == rel.orderPrice && item.payMethod == rel.payMethod,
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
          return item.fundName == rel.fundName && item.orderPrice == rel.orderPrice && item.payMethod == rel.payMethod;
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

  /// 左リストの上の「yellow: ○/○」（年と月の両方を選んでいるときだけ、背景がうすい黄色のカードの数／左リストの全部の数）
  Widget _leftHeader({required List<ToushiShintakuHistoryModel> leftList}) {
    final int yellowCount = leftList
        .where(
          (ToushiShintakuHistoryModel item) =>
              (rightListKind == RightListKind.date) ? dateLinks[item] != null : links[item] != null,
        )
        .length;

    return Container(
      color: Theme.of(context).scaffoldBackgroundColor,
      padding: const EdgeInsets.only(left: 10),
      alignment: Alignment.centerLeft,
      child: (selectedYear != null && selectedMonth != null)
          ? Text(
              'yellow: $yellowCount/${leftList.length}',
              style: const TextStyle(fontSize: 12, color: Colors.yellowAccent),
            )
          : null,
    );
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

    for (int j = 0; j < relationalIdData.length; j++) {
      final RelationalIdModel rel = relationalIdData[j];

      // 年を選んでいないとき（何も選んでいない・月だけ）は、全部出す
      if (periodEnd == '') {
        result.add(j);
        continue;
      }

      // 期間の終わりまでに、この銘柄を一度でも買っているか
      final bool boughtBefore = toushiShintakuHistoryState.toushiShintakuHistoryList.any(
        (ToushiShintakuHistoryModel item) =>
            (item.relationalId == rel.relationalId ||
                (item.relationalId == 0 && item.fundName == rel.fundName && item.accountKind == rel.accountKind)) &&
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

  //     // 「重複」ボタンで選んでいる組（同じファンド名）のカードは、その期間に買っていなくても全部出す
  //     final bool inHighlightedDuplicate = highlightedDuplicateFundName != null && rel.fundName == highlightedDuplicateFundName;

  //     // if (bought) {
  //     if (bought || inHighlightedDuplicate) {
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
      itemExtent: rightItemExtent,
      itemCount: costChangeDateList.length,
      itemBuilder: (BuildContext context, int j) {
        final CostChangeDateModel costChange = costChangeDateList[j];

        final int count = dateLinks.values.where((String v) => v == costChange.date).length;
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
                border: Border.all(color: selected ? Colors.red : Colors.white70, width: 2),
              ),
              child: Row(
                children: <Widget>[
                  // margin 8 + border 2 + この4 + 左右のpadding 6 + 半径10 = 30（dotInset）
                  const SizedBox(width: 4),
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => _onTapRed(j),
                    child: Padding(
                      // 指で押しやすいように、触れる範囲を丸より大きくする
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 14),
                      child: _dot(const Color(0xFFE8352B)),
                    ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        const SizedBox(height: 8),
                        // 日付
                        Text(costChange.date, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                        // 取得総額の増減（lifetime の緑色の数字）
                        Text(
                          '${(costChange.costDiff > 0) ? '+' : ''}${costChange.costDiff}円',
                          style: const TextStyle(fontSize: 10, color: Colors.greenAccent),
                        ),
                        // その日の取得総額
                        Text('${costChange.cost}円', style: const TextStyle(fontSize: 10, color: Colors.grey)),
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
            if (selectedYear != null && selectedMonth != null) ...<Widget>[
              // 「date」のカードにはファンド名が無いので、虫メガネは出さない
              // // 目の左の虫メガネのアイコン：押すと、このカードと同じ金額の取引を左リストから探して、枠を黄色にする。もう一度押すと元に戻す
              // Positioned(
              //   right: 52,
              //   bottom: 4,
              //   child: GestureDetector(
              //     behavior: HitTestBehavior.opaque,
              //     onTap: () => _onTapSearchAmount(key: 'date:${costChange.date}', amount: costChange.costDiff),
              //     child: Padding(
              //       padding: const EdgeInsets.all(12),
              //       child: Icon(
              //         Icons.search,
              //         size: 22,
              //         color: (searchKey == 'date:${costChange.date}') ? Colors.yellowAccent : Colors.white38,
              //       ),
              //     ),
              //   ),
              // ),
              Positioned(
                // アイコンのまわりの押せる範囲（padding 12）を広げた分、位置を外側に寄せて、見た目の位置は前とほぼ同じにする
                right: 6,
                bottom: 4,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => setState(() => focusedDate = (focusedDate == costChange.date) ? null : costChange.date),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Icon(
                      (focusedDate == costChange.date) ? Icons.visibility : Icons.visibility_outlined,
                      size: 22,
                      color: (focusedDate == costChange.date) ? dateColor : Colors.white38,
                    ),
                  ),
                ),
              ),
            ],
          ],
        );
      },
    );
  }

  /// 「rel」が押されたときの右リスト（relational_id_data.dart のデータ）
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

    // relational_id ごとの、いちばん新しい注文日（テーブルの relational_id で数える）
    // 年・月を選んでいるときは、その期間より前の取引の中で、いちばん新しい注文日（＝前回買った日）にする
    String periodStart = '';
    if (selectedYear != null && selectedMonth != null) {
      periodStart = '$selectedYear-${selectedMonth.toString().padLeft(2, '0')}';
    } else if (selectedYear != null) {
      periodStart = selectedYear.toString();
    }

    final Map<int, String> lastOrderDateMap = <int, String>{};
    for (final ToushiShintakuHistoryModel item in toushiShintakuHistoryState.toushiShintakuHistoryList) {
      if (item.relationalId == 0) {
        continue;
      }

      // 期間の始まりより前の取引だけを見る（月だけを選んでいるときは、全期間で見る）
      if (periodStart != '' && item.orderDate.compareTo(periodStart) >= 0) {
        continue;
      }

      final String? lastDate = lastOrderDateMap[item.relationalId];
      if (lastDate == null || item.orderDate.compareTo(lastDate) > 0) {
        lastOrderDateMap[item.relationalId] = item.orderDate;
      }
    }

    // rel のデータ全体（relational_id_data.dart の24件）での、ファンド名ごとの件数（2件以上なら「重複」）
    final Map<String, int> fundNameCountInRelList = <String, int>{};
    for (final RelationalIdModel rel in relationalIdData) {
      fundNameCountInRelList[rel.fundName] = (fundNameCountInRelList[rel.fundName] ?? 0) + 1;
    }

    // 「重複」の組（同じファンド名）ごとのラベルの色。rel のデータで先に出てくる組から順に、48色を割り当てる
    final List<Color> fortyEightColor = Utility().getFortyEightColor();
    final Map<String, Color> duplicateColorMap = <String, Color>{};
    for (final RelationalIdModel rel in relationalIdData) {
      if ((fundNameCountInRelList[rel.fundName] ?? 0) >= 2 && !duplicateColorMap.containsKey(rel.fundName)) {
        duplicateColorMap[rel.fundName] = fortyEightColor[duplicateColorMap.length % fortyEightColor.length];
      }
    }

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
                // 赤丸で選んでいるときは赤、「重複」ボタンで選んだ組のカードと、左のカードの目で選んだ取引に当てはまるカードは黄色
                // border: Border.all(color: selected ? Colors.red : Colors.white70, width: 2),
                border: Border.all(
                  color: selected
                      ? Colors.red
                      : (highlightedDuplicateFundName == rel.fundName || _isLeftEyeHit(rel))
                      ? Colors.yellowAccent
                      : Colors.white70,
                  width: 2,
                ),
              ),
              child: Row(
                children: <Widget>[
                  // margin 8 + border 2 + この4 + 左右のpadding 6 + 半径10 = 30（dotInset）
                  const SizedBox(width: 4),
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => _onTapRed(j),
                    child: Padding(
                      // 指で押しやすいように、触れる範囲を丸より大きくする
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 14),
                      child: _dot(const Color(0xFFE8352B)),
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
                          '最終：${lastOrderDateMap[rel.relationalId] ?? 'なし'}',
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
            // rel のデータの中に、同じファンド名のものがほかにもあるときは、右上に「重複」と出す（年・月の選択に関係なく、いつも出す）
            // if (yearOrMonthSelected && count >= 2)
            if ((fundNameCountInRelList[rel.fundName] ?? 0) >= 2)
              Positioned(
                // 押せる範囲（padding 6）を広げた分、位置を外側に寄せる
                top: 6,
                right: 8,
                // 押すと、同じ組（同じ色のラベル）のカードの枠を黄色にする。もう一度押すと元に戻す
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => setState(() {
                    highlightedDuplicateFundName = (highlightedDuplicateFundName == rel.fundName) ? null : rel.fundName;
                  }),
                  child: Padding(
                    padding: const EdgeInsets.all(6),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                      decoration: BoxDecoration(
                        // 「重複」の組ごとに色を変える。押しているときは、その色で塗る
                        color: (highlightedDuplicateFundName == rel.fundName)
                            ? (duplicateColorMap[rel.fundName] ?? Colors.orangeAccent).withValues(alpha: 0.3)
                            : null,
                        border: Border.all(color: duplicateColorMap[rel.fundName] ?? Colors.orangeAccent),
                        borderRadius: BorderRadius.circular(3),
                      ),
                      child: Text(
                        '重複',
                        style: TextStyle(fontSize: 11, color: duplicateColorMap[rel.fundName] ?? Colors.orangeAccent),
                      ),
                    ),
                  ),
                ),
              ),
            // 右下の目のアイコン：押すと、このカード以外の線を消す。もう一度押すと元に戻す
            // 押しやすいように、カードの右と下の端から少し離す
            // 年と月の両方を選んでいるとき（投入済みの線が出るとき）だけ出す
            if (selectedYear != null && selectedMonth != null) ...<Widget>[
              // 目の左の虫メガネのアイコン：押すと、このカードとファンド名・注文金額・支払方法の全部が同じ取引を左リストから探して、枠を黄色にする。もう一度押すと元に戻す
              Positioned(
                right: 52,
                bottom: 4,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => _onTapSearchRel(j),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Icon(
                      Icons.search,
                      size: 22,
                      color: searchRelIndexSet.contains(j) ? Colors.yellowAccent : Colors.white38,
                    ),
                  ),
                ),
              ),
              Positioned(
                // アイコンのまわりの押せる範囲（padding 12）を広げた分、位置を外側に寄せて、見た目の位置は前とほぼ同じにする
                right: 6,
                bottom: 4,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => setState(() => focusedRelIndex = (focusedRelIndex == j) ? null : j),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Icon(
                      (focusedRelIndex == j) ? Icons.visibility : Icons.visibility_outlined,
                      size: 22,
                      color: (focusedRelIndex == j) ? relColor : Colors.white38,
                    ),
                  ),
                ),
              ),
            ],
          ],
        );
      },
    );
  }

  /// 左の箱の「rel：」「date：」の行（紐付いていないときは「未設定」を黄色で出す）
  Widget _linkText({required String label, required String? value}) {
    return Text.rich(
      TextSpan(
        text: '$label：',
        children: <TextSpan>[
          TextSpan(
            text: value ?? '未設定',
            style: (value == null) ? const TextStyle(color: Colors.yellowAccent) : null,
          ),
        ],
      ),
      style: const TextStyle(fontSize: 10, color: Colors.grey),
    );
  }

  ///
  Widget _dot(Color color, {Color borderColor = const Color(0xFF1B2A38), double borderWidth = 2}) {
    return Container(
      width: dotRadius * 2,
      height: dotRadius * 2,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color,
        border: Border.all(color: borderColor, width: borderWidth),
      ),
    );
  }
}
