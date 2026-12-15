import 'package:flutter/material.dart';

/// 左の箱の「rel：」「date：」の行（紐付いていないときは「未設定」を黄色で出す）
class LinkText extends StatelessWidget {
  const LinkText({super.key, required this.label, required this.value});

  final String label;
  final String? value;

  ///
  @override
  Widget build(BuildContext context) {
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
}
