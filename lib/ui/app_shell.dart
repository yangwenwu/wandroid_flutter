import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/models.dart';
import '../state/app_state.dart';
import 'article_list.dart';
import 'categories_view.dart';
import 'mine_view.dart';
import 'navigation_view.dart';
import 'screens.dart';
import 'search_view.dart';

/// 应用主壳：4 个 Tab 用 IndexedStack 保活，子页面用 Navigator 打开。
class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  static const List<String> _titles = <String>['首页', '体系', '项目', '我的'];

  int _selected = 0;

  void _push(Widget page) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final notice = appState.notice;
    if (notice != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final appState = context.read<AppState>();
        final current = appState.notice;
        if (current == null) return;
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(current)));
        appState.clearNotice();
      });
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(_titles[_selected]),
        actions: <Widget>[
          if (_selected == 0)
            IconButton(
              icon: const Icon(Icons.search),
              tooltip: '搜索',
              onPressed: () => _push(const SearchScreen()),
            ),
          if (_selected == 1)
            IconButton(
              icon: const Icon(Icons.explore_outlined),
              tooltip: '导航',
              onPressed: () => _push(const NavigationScreen()),
            ),
          if (_selected == 2)
            IconButton(
              icon: const Icon(Icons.new_releases_outlined),
              tooltip: '最新项目',
              onPressed: () => _push(const ArticleListScreen(
                listKey: ListKey(ListKind.latestProject),
                title: '最新项目',
              )),
            ),
        ],
      ),
      body: IndexedStack(
        index: _selected,
        children: const <Widget>[
          ArticleListView(
            listKey: ListKey(ListKind.home),
            home: true,
          ),
          CategoriesView(isProject: false),
          CategoriesView(isProject: true),
          MineView(),
        ],
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selected,
        type: BottomNavigationBarType.fixed,
        onTap: (index) => setState(() => _selected = index),
        items: const <BottomNavigationBarItem>[
          BottomNavigationBarItem(
            icon: Icon(Icons.home_outlined),
            activeIcon: Icon(Icons.home),
            label: '首页',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.category_outlined),
            activeIcon: Icon(Icons.category),
            label: '体系',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.folder_outlined),
            activeIcon: Icon(Icons.folder),
            label: '项目',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person_outline),
            activeIcon: Icon(Icons.person),
            label: '我的',
          ),
        ],
      ),
    );
  }
}
