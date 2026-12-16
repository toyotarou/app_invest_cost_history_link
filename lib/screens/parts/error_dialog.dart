import 'package:flutter/material.dart';

/// エラーダイアログ（lifetime の error_dialog と同じ形。閉じるボタンは置かず、外をタップすると閉じる）
// ignore: non_constant_identifier_names
Future<void> error_dialog({required BuildContext context, required String title, required String content}) {
  return showDialog<void>(
    context: context,
    builder: (BuildContext context) {
      return AlertDialog(
        backgroundColor: Colors.blueGrey.withValues(alpha: 0.3),
        title: Text(title, style: const TextStyle(fontSize: 12)),
        content: Text(content, style: const TextStyle(fontSize: 12)),
      );
    },
  );
}
