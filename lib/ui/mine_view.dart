import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/models.dart';
import '../state/app_state.dart';
import 'auth_screen.dart';
import 'screens.dart';

/// 「我的」Tab：登录态、积分、我的收藏 / 分享、退出登录。
class MineView extends StatelessWidget {
  const MineView({super.key});

  void _push(BuildContext context, Widget page) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final profile = appState.profile;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const SizedBox(height: 12),
          if (profile == null) ...<Widget>[
            Text('尚未登录',
                style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 12),
            const Text('登录后可以查看收藏和积分'),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: () => _push(context, const AuthScreen()),
              child: const Text('登录 / 注册'),
            ),
            const SizedBox(height: 24),
            const Text(
              '登录状态会保存在本机，重启应用后仍然有效。',
              style: TextStyle(fontSize: 12),
            ),
          ] else ...<Widget>[
            Text(profile.name,
                style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 12),
            Text('积分：${profile.coins.isEmpty ? "--" : profile.coins}    '
                '排名：${profile.rank.isEmpty ? "--" : profile.rank}'),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: () => _push(
                  context,
                  const ArticleListScreen(
                    listKey: ListKey(ListKind.favorites),
                    title: '我的收藏',
                  ),
                ),
                child: const Text('我的收藏'),
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: () => _push(
                  context,
                  const ArticleListScreen(
                    listKey: ListKey(ListKind.shares),
                    title: '我的分享',
                  ),
                ),
                child: const Text('我的分享'),
              ),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: appState.authBusy
                  ? null
                  : () => unawaited(appState.logout()),
              child: const Text('退出登录'),
            ),
          ],
        ],
      ),
    );
  }
}
