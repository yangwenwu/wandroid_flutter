import 'package:flutter/material.dart';

import '../data/native_bridge.dart';

class CenterMessage extends StatelessWidget {
  final String text;

  const CenterMessage(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    return Center(child: Text(text, textAlign: TextAlign.center));
  }
}

class ErrorMessage extends StatelessWidget {
  final String text;
  final VoidCallback retry;

  const ErrorMessage(this.text, {required this.retry, super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(text, textAlign: TextAlign.center),
            const SizedBox(height: 8),
            TextButton(onPressed: retry, child: const Text('重试')),
          ],
        ),
      ),
    );
  }
}

/// 只打开 http/https 链接，交给系统浏览器处理。
Future<void> openExternal(BuildContext context, String url) async {
  final uri = Uri.tryParse(url);
  if (uri == null || (uri.scheme != 'http' && uri.scheme != 'https')) return;
  final launched = await NativeBridge.openUrl(url);
  if (!launched && context.mounted) {
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('无法打开链接')));
  }
}
