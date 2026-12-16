// ignore_for_file: non_constant_identifier_names

import 'package:flutter/material.dart';

/// アプリ共通のダイアログ（lifetime の LifetimeDialog と同じ形）
/// 閉じるボタンは置かず、ダイアログの外をタップすると閉じる
Future<void> InvestDialog({
  required BuildContext context,
  required Widget widget,
  double paddingTop = 0,
  double paddingRight = 0,
  double paddingBottom = 0,
  double paddingLeft = 0,
}) {
  return showDialog<void>(
    context: context,
    barrierColor: Colors.blueGrey.withValues(alpha: 0.3),
    builder: (_) {
      return Container(
        padding: EdgeInsets.only(top: paddingTop, right: paddingRight, bottom: paddingBottom, left: paddingLeft),
        child: Dialog(
          backgroundColor: Colors.blueGrey.withValues(alpha: 0.3),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
          insetPadding: const EdgeInsets.all(30),
          child: widget,
        ),
      );
    },
  );
}
