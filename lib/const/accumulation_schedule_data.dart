import '../models/accumulation_schedule_model.dart';

/// 積立設定の一覧（証券会社の「積立設定一覧」の画面から作成。2026-12-18 時点で24件）
/// 毎月何日に積み立てる（引き落とされる）かの情報源。積立指定日の順に並べている
/// 積立を追加・変更・解除したときは、ここを書き換える
const List<AccumulationScheduleModel> accumulationScheduleData = <AccumulationScheduleModel>[
  // 毎月3日
  AccumulationScheduleModel(
    fundName: '楽天レバレッジNASDAQ-100(レバナス)',
    payMethod: '証券口座',
    orderPrice: 10000,
    accountKind: '特定',
    scheduledDay: 3,
  ),

  /// 4

  // 毎月5日
  AccumulationScheduleModel(
    fundName: 'eMAXIS Slim 米国株式(S&P500)',
    payMethod: '証券口座',
    orderPrice: 20000,
    accountKind: 'NISAつみたて投資枠',
    scheduledDay: 5,
  ),
  AccumulationScheduleModel(
    fundName: 'たわらノーロード S&P500',
    payMethod: '証券口座',
    orderPrice: 3333,
    accountKind: 'NISAつみたて投資枠',
    scheduledDay: 5,
  ),

  /// 6,7

  // 毎月8日
  AccumulationScheduleModel(
    fundName: 'NZAM・ベータ S&P500',
    payMethod: 'クレジットカード決済',
    orderPrice: 30000,
    accountKind: 'NISA成長投資枠',
    scheduledDay: 8,
  ),
  AccumulationScheduleModel(
    fundName: 'eMAXIS Slim 米国株式(S&P500)',
    payMethod: 'クレジットカード決済',
    orderPrice: 10000,
    accountKind: '特定',
    scheduledDay: 8,
  ),
  AccumulationScheduleModel(
    fundName: 'eMAXIS Slim 米国株式(S&P500)',
    payMethod: 'クレジットカード決済',
    orderPrice: 10000,
    accountKind: 'NISAつみたて投資枠',
    scheduledDay: 8,
  ),
  AccumulationScheduleModel(
    fundName: 'iFree S&P500インデックス',
    payMethod: 'クレジットカード決済',
    orderPrice: 20000,
    accountKind: 'NISAつみたて投資枠',
    scheduledDay: 8,
  ),
  AccumulationScheduleModel(
    fundName: 'iFreeNEXT インド株インデックス',
    payMethod: 'クレジットカード決済',
    orderPrice: 10000,
    accountKind: '特定',
    scheduledDay: 8,
  ),
  AccumulationScheduleModel(
    fundName: 'iTrust インド株式',
    payMethod: 'クレジットカード決済',
    orderPrice: 10000,
    accountKind: '特定',
    scheduledDay: 8,
  ),
  AccumulationScheduleModel(
    fundName: '楽天・全米株式インデックス・ファンド(楽天・VTI)',
    payMethod: 'クレジットカード決済',
    orderPrice: 10000,
    accountKind: '特定',
    scheduledDay: 8,
  ),

  // 毎月9日
  AccumulationScheduleModel(
    fundName: 'Tracers MSCIオール・カントリー・インデックス(全世界株式)',
    payMethod: '証券口座',
    orderPrice: 10000,
    accountKind: 'NISA成長投資枠',
    scheduledDay: 9,
  ),

  /// 10

  // 毎月11日
  AccumulationScheduleModel(
    fundName: 'iFree S&P500インデックス',
    payMethod: '証券口座',
    orderPrice: 20000,
    accountKind: '特定',
    scheduledDay: 11,
  ),
  AccumulationScheduleModel(
    fundName: '楽天・全米株式インデックス・ファンド(楽天・VTI)',
    payMethod: '証券口座',
    orderPrice: 20000,
    accountKind: 'NISA成長投資枠',
    scheduledDay: 11,
  ),

  /// 12,13,14

  // 毎月15日
  AccumulationScheduleModel(
    fundName: 'eMAXIS Slim 米国株式(S&P500)',
    payMethod: '証券口座',
    orderPrice: 10000,
    accountKind: 'NISA成長投資枠',
    scheduledDay: 15,
  ),
  AccumulationScheduleModel(
    fundName: 'iFree S&P500インデックス',
    payMethod: '証券口座',
    orderPrice: 10000,
    accountKind: 'NISA成長投資枠',
    scheduledDay: 15,
  ),
  AccumulationScheduleModel(
    fundName: 'たわらノーロード 先進国株式',
    payMethod: '楽天ペイ残高',
    orderPrice: 10000,
    accountKind: 'NISA成長投資枠',
    scheduledDay: 15,
  ),

  // 毎月16日
  AccumulationScheduleModel(
    fundName: '楽天・プラス・オールカントリー株式インデックス・ファンド(楽天・プラス・オールカントリー)',
    payMethod: '証券口座',
    orderPrice: 10000,
    accountKind: 'NISA成長投資枠',
    scheduledDay: 16,
  ),

  /// 17

  // 毎月18日
  AccumulationScheduleModel(
    fundName: 'eMAXIS Slim 国内債券インデックス',
    payMethod: '証券口座',
    orderPrice: 10000,
    accountKind: 'NISA成長投資枠',
    scheduledDay: 18,
  ),
  AccumulationScheduleModel(
    fundName: 'eMAXIS Slim 先進国債券インデックス(除く日本)',
    payMethod: '証券口座',
    orderPrice: 10000,
    accountKind: 'NISA成長投資枠',
    scheduledDay: 18,
  ),

  // 毎月19日
  AccumulationScheduleModel(
    fundName: 'eMAXIS Slim 全世界株式(オール・カントリー)(オルカン)',
    payMethod: '楽天ペイ残高',
    orderPrice: 6667,
    accountKind: 'NISAつみたて投資枠',
    scheduledDay: 19,
  ),
  AccumulationScheduleModel(
    fundName: 'iFree S&P500インデックス',
    payMethod: '証券口座',
    orderPrice: 30000,
    accountKind: 'NISAつみたて投資枠',
    scheduledDay: 19,
  ),

  /// 20,21

  // 毎月22日
  AccumulationScheduleModel(
    fundName: 'iFreeNEXT FANG+インデックス',
    payMethod: '証券口座',
    orderPrice: 10000,
    accountKind: 'NISA成長投資枠',
    scheduledDay: 22,
  ),

  /// 23

  // 毎月24日
  AccumulationScheduleModel(
    fundName: '(アムンディ・インデックスシリーズ)オールカントリー・高配当株',
    payMethod: '証券口座',
    orderPrice: 10000,
    accountKind: 'NISA成長投資枠',
    scheduledDay: 24,
  ),

  // 毎月25日
  AccumulationScheduleModel(
    fundName: 'iFree S&P500インデックス',
    payMethod: '楽天ペイ残高',
    orderPrice: 10000,
    accountKind: 'NISAつみたて投資枠',
    scheduledDay: 25,
  ),

  /// 26,27,28
];
