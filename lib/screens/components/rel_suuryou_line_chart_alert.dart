import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../extensions/extensions.dart';
import '../../models/relational_id_model.dart';
import '../../models/toushi_shintaku_history_model.dart';

/// 購入履歴のダイアログのお金のアイコンを押したときのダイアログの中身
/// 押したカードの「積立購入」「再投資」の取引の、買えた口数（suuryou）を折れ線グラフにする（x 軸は注文日、y 軸は口数）
/// lifetime の yearly_assets_line_chart_alert.dart と同じ作り（線のグラフと目盛りのグラフを重ねる・拡大ボタン）
class RelSuuryouLineChartAlert extends StatefulWidget {
  const RelSuuryouLineChartAlert({super.key, required this.rel, required this.itemList});

  /// 押したカードのデータ
  final RelationalIdModel rel;

  /// 押したカードの取引（「積立購入」以外も入っていてよい。ここで「積立購入」だけにする）
  final List<ToushiShintakuHistoryModel> itemList;

  @override
  State<RelSuuryouLineChartAlert> createState() => _RelSuuryouLineChartAlertState();
}

class _RelSuuryouLineChartAlertState extends State<RelSuuryouLineChartAlert> {
  /// 線を引くグラフ（目盛りなし・タップで中身を出す）
  LineChartData graphData = LineChartData();

  /// 目盛りだけのグラフ（線なし）
  LineChartData graphData2 = LineChartData();

  List<FlSpot> _flspots = <FlSpot>[];

  /// グラフの点の順番 → 取引（タップしたときに日付・金額・基準価額を出す）
  List<ToushiShintakuHistoryModel> _itemList = <ToushiShintakuHistoryModel>[];

  /// 拡大モード（拡大中は、ピンチで拡大・指で移動できる）
  bool _zoomMode = false;

  final TransformationController _transformationController = TransformationController();

  /// 今の拡大率（拡大しても線が太くならないように、線の太さをこれで割る）
  double _currentScale = 1.0;

  /// y 軸の上と下
  int graphMin = 0;
  int graphMax = 0;

  ///
  @override
  void initState() {
    super.initState();

    _transformationController.addListener(_onTransformChanged);
  }

  ///
  @override
  void dispose() {
    _transformationController.removeListener(_onTransformChanged);
    _transformationController.dispose();
    super.dispose();
  }

  ///
  void _onTransformChanged() {
    final double scale = _transformationController.value.getMaxScaleOnAxis();
    if (scale != _currentScale) {
      setState(() {
        _currentScale = scale;
      });
    }
  }

  ///
  @override
  Widget build(BuildContext context) {
    _setChartData();

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: DefaultTextStyle(
          style: const TextStyle(color: Colors.white),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                // 太い白線の上（タイトル・ファンド名・口座区分・支払方法）は、購入履歴と同じく角丸の半透明の黒の下敷きで囲む
                Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.75),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      // 拡大のボタンは、グラフの黒い下敷きの下に移した
                      Text('購入口数　rel ${widget.rel.relationalId}'),
                      const SizedBox(height: 6),
                      Text(widget.rel.fundName, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                      Text(widget.rel.accountKind, style: const TextStyle(fontSize: 12, color: Colors.lightBlue)),
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: Text(
                              widget.rel.payMethod,
                              style: const TextStyle(fontSize: 12, color: Colors.lightGreen),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Text(
                            // '${widget.rel.orderPrice.toCurrency()}円　積立購入 ${_flspots.length}件',
                            '${widget.rel.orderPrice.toCurrency()}円　${_flspots.length}件',
                            style: const TextStyle(fontSize: 12, color: Color(0xFFFBB6CE)),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Divider(color: Colors.white.withValues(alpha: 0.4), thickness: 5),
                // グラフも、角丸の半透明の黒の下敷きで囲む
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.75),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    clipBehavior: Clip.antiAlias,
                    padding: const EdgeInsets.fromLTRB(4, 16, 4, 16),
                    child: _flspots.isEmpty
                        ? const Center(
                            child: Text('積立購入・再投資のデータがありません', style: TextStyle(color: Colors.grey)),
                          )
                        : _zoomMode
                        ? InteractiveViewer(
                            transformationController: _transformationController,
                            minScale: 1.0,
                            maxScale: 10.0,
                            child: AbsorbPointer(
                              child: Stack(children: <Widget>[LineChart(graphData2), LineChart(graphData)]),
                            ),
                          )
                        : Stack(children: <Widget>[LineChart(graphData2), LineChart(graphData)]),
                  ),
                ),
                // グラフの黒い下敷きの下の右側：拡大のボタン
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: <Widget>[
                    // 拡大中だけ、元の大きさに戻すボタンを出す
                    if (_zoomMode)
                      IconButton(
                        onPressed: () => setState(() {
                          _transformationController.value = Matrix4.identity();
                          _currentScale = 1.0;
                        }),
                        icon: const Icon(Icons.lock_reset),
                      ),
                    // 拡大モードの切り替え
                    IconButton(
                      onPressed: () {
                        setState(() {
                          _zoomMode = !_zoomMode;
                          if (!_zoomMode) {
                            _transformationController.value = Matrix4.identity();
                            _currentScale = 1.0;
                          }
                        });
                      },
                      icon: Icon(Icons.expand, color: _zoomMode ? Colors.yellowAccent : Colors.white),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// グラフのデータを作る
  void _setChartData() {
    // 「積立購入」と「再投資」（分配金で自動で買ったもの）を、注文日の古い順（同じ日なら id の小さい順）に並べる
    // （償還・スポット購入は入れない）
    // _itemList =
    //     widget.itemList.where((ToushiShintakuHistoryModel item) => item.dealKind == '積立購入').toList()
    _itemList =
        widget.itemList
            .where((ToushiShintakuHistoryModel item) => item.dealKind == '積立購入' || item.dealKind == '再投資')
            .toList()
          ..sort((ToushiShintakuHistoryModel a, ToushiShintakuHistoryModel b) {
            final int compare = a.orderDate.compareTo(b.orderDate);
            return (compare != 0) ? compare : a.id.compareTo(b.id);
          });

    _flspots = <FlSpot>[];
    for (int i = 0; i < _itemList.length; i++) {
      _flspots.add(FlSpot(i.toDouble(), _itemList[i].suuryou.toDouble()));
    }

    if (_flspots.isEmpty) {
      return;
    }

    // y 軸：0 から、いちばん多い口数より少し上（1,000口単位で切り上げ）まで
    final int maxSuuryou = _itemList
        .map((ToushiShintakuHistoryModel item) => item.suuryou)
        .reduce((int a, int b) => (a > b) ? a : b);
    graphMin = 0;
    graphMax = ((maxSuuryou * 1.1) / 1000).ceil() * 1000;
    if (graphMax == 0) {
      graphMax = 1000;
    }

    // 点が1つだけのときは、x 軸の幅が 0 にならないようにする
    final double maxX = (_flspots.length == 1) ? 1 : _flspots.length.toDouble() - 1;

    graphData = LineChartData(
      minX: 0,
      maxX: maxX,
      minY: graphMin.toDouble(),
      maxY: graphMax.toDouble(),

      lineTouchData: LineTouchData(
        touchTooltipData: LineTouchTooltipData(
          tooltipRoundedRadius: 2,
          fitInsideHorizontally: true,
          fitInsideVertically: true,
          getTooltipColor: (LineBarSpot touchedSpot) => Colors.blueGrey.withValues(alpha: 0.3),
          getTooltipItems: (List<LineBarSpot> touchedSpots) {
            return touchedSpots.map((LineBarSpot s) {
              final int x = s.x.toInt();
              if (x < 0 || x >= _itemList.length) {
                return null;
              }

              final ToushiShintakuHistoryModel item = _itemList[x];

              return LineTooltipItem(
                '${item.orderDate}\n',
                const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
                textAlign: TextAlign.left,
                children: <TextSpan>[
                  TextSpan(
                    text: '${item.suuryou.toCurrency()}口\n',
                    style: const TextStyle(color: Colors.orangeAccent, fontSize: 12),
                  ),
                  TextSpan(
                    text: '${item.payPrice.toCurrency()}円 ÷ ${item.kijunPrice.toCurrency()}円 × 10,000',
                    style: const TextStyle(color: Colors.white70, fontSize: 10),
                  ),
                ],
              );
            }).toList();
          },
        ),
      ),

      // 年が変わるところに、縦の線を引く（lifetime と同じピンク）。月が変わるところは、うすい白
      gridData: FlGridData(
        verticalInterval: 1,
        getDrawingVerticalLine: (double value) {
          final int idx = value.toInt();
          if (idx <= 0 || idx >= _itemList.length) {
            return const FlLine(color: Colors.transparent, strokeWidth: 1);
          }

          if (_itemList[idx].orderDate.substring(0, 4) != _itemList[idx - 1].orderDate.substring(0, 4)) {
            return FlLine(color: const Color(0xFFFBB6CE).withValues(alpha: 0.3), strokeWidth: 3);
          }

          // 月が変わるところには、うすい白の縦の線を引く
          if (_itemList[idx].orderDate.substring(0, 7) != _itemList[idx - 1].orderDate.substring(0, 7)) {
            return FlLine(color: Colors.white.withValues(alpha: 0.12), strokeWidth: 1);
          }

          return const FlLine(color: Colors.transparent, strokeWidth: 1);
        },
        getDrawingHorizontalLine: (double value) => FlLine(color: Colors.white.withValues(alpha: 0.1), strokeWidth: 1),
      ),

      titlesData: const FlTitlesData(show: false),
      borderData: FlBorderData(show: false),

      lineBarsData: <LineChartBarData>[
        LineChartBarData(
          spots: _flspots,
          color: Colors.orangeAccent,
          dotData: FlDotData(
            getDotPainter: (FlSpot spot, double percent, LineChartBarData bar, int index) =>
                FlDotCirclePainter(radius: 2 / _currentScale, color: Colors.orangeAccent),
          ),
          barWidth: 1.5 / _currentScale,
        ),
      ],
    );

    // 目盛りだけのグラフ（左右に口数、下に年）
    graphData2 = LineChartData(
      minX: 0,
      maxX: maxX,
      minY: graphMin.toDouble(),
      maxY: graphMax.toDouble(),

      borderData: FlBorderData(show: false),
      lineTouchData: const LineTouchData(enabled: false),
      gridData: const FlGridData(show: false),

      titlesData: FlTitlesData(
        topTitles: const AxisTitles(),
        rightTitles: const AxisTitles(),

        leftTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            reservedSize: 50,
            getTitlesWidget: (double value, TitleMeta meta) {
              if (value == graphMax) {
                return const SizedBox();
              }
              return SideTitleWidget(
                space: 4,
                axisSide: AxisSide.left,
                child: Text(value.toInt().toCurrency(), style: const TextStyle(fontSize: 10)),
              );
            },
          ),
        ),

        // 下は、その年の最初の点のところに年を出す
        bottomTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            reservedSize: 24,
            interval: 1,
            getTitlesWidget: (double value, TitleMeta meta) {
              final int idx = value.toInt();
              if (value != idx.toDouble() || idx < 0 || idx >= _itemList.length) {
                return const SizedBox();
              }

              final String year = _itemList[idx].orderDate.substring(0, 4);
              if (idx > 0 && _itemList[idx - 1].orderDate.substring(0, 4) == year) {
                return const SizedBox();
              }

              return SideTitleWidget(
                space: 4,
                axisSide: AxisSide.bottom,
                child: Text(year, style: const TextStyle(fontSize: 10)),
              );
            },
          ),
        ),
      ),

      lineBarsData: <LineChartBarData>[],
    );

    // 線のグラフも、目盛りのグラフと同じ場所に描くように、左と下の幅をあけておく（中身は出さない）
    graphData = graphData.copyWith(
      titlesData: FlTitlesData(
        topTitles: const AxisTitles(),
        rightTitles: const AxisTitles(),
        leftTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            reservedSize: 50,
            getTitlesWidget: (double value, TitleMeta meta) => const SizedBox(),
          ),
        ),
        bottomTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            reservedSize: 24,
            getTitlesWidget: (double value, TitleMeta meta) => const SizedBox(),
          ),
        ),
      ),
    );
  }
}
