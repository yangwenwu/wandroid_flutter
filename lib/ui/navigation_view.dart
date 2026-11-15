import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/app_state.dart';
import 'common.dart';

/// 「导航」子页面：按分组列出常用站点链接。
class NavigationScreen extends StatefulWidget {
  const NavigationScreen({super.key});

  @override
  State<NavigationScreen> createState() => _NavigationScreenState();
}

class _NavigationScreenState extends State<NavigationScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final appState = context.read<AppState>();
      if (appState.navigation.isEmpty) unawaited(appState.loadNavigation());
    });
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();

    Widget body;
    if (appState.navigationLoading && appState.navigation.isEmpty) {
      body = const CenterMessage('正在加载…');
    } else if (appState.navigationError != null &&
        appState.navigation.isEmpty) {
      body = ErrorMessage(
        appState.navigationError!,
        retry: () => unawaited(appState.loadNavigation()),
      );
    } else if (appState.navigation.isEmpty) {
      body = const CenterMessage('暂无导航');
    } else {
      body = ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        children: <Widget>[
          for (final group in appState.navigation) ...<Widget>[
            Padding(
              padding: const EdgeInsets.only(top: 14, bottom: 6),
              child: Text(group.name,
                  style: Theme.of(context).textTheme.titleMedium),
            ),
            for (final article in group.articles)
              InkWell(
                onTap: () => unawaited(openExternal(context, article.link)),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Text(
                    article.title,
                    style: TextStyle(
                        color: Theme.of(context).colorScheme.primary),
                  ),
                ),
              ),
          ],
        ],
      );
    }

    return Scaffold(appBar: AppBar(title: const Text('导航')), body: body);
  }
}
