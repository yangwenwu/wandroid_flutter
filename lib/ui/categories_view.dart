import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/models.dart';
import '../state/app_state.dart';
import 'common.dart';
import 'screens.dart';

/// 「体系」与「项目」两个 Tab 共用，展示一级/二级分类。
class CategoriesView extends StatefulWidget {
  final bool isProject;

  const CategoriesView({super.key, required this.isProject});

  @override
  State<CategoriesView> createState() => _CategoriesViewState();
}

class _CategoriesViewState extends State<CategoriesView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final appState = context.read<AppState>();
      final current = widget.isProject ? appState.projects : appState.tree;
      if (current.items.isEmpty && !current.loading) {
        _load();
      }
    });
  }

  void _load() {
    final appState = context.read<AppState>();
    if (widget.isProject) {
      unawaited(appState.loadProjects());
    } else {
      unawaited(appState.loadTree());
    }
  }

  void _open(WanCategory category) {
    final key = ListKey(
      widget.isProject ? ListKind.project : ListKind.category,
      id: category.id,
    );
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => ArticleListScreen(listKey: key, title: category.name),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final current = widget.isProject ? appState.projects : appState.tree;

    if (current.loading && current.items.isEmpty) {
      return const CenterMessage('正在加载…');
    }
    if (current.error != null && current.items.isEmpty) {
      return ErrorMessage(current.error!, retry: _load);
    }
    if (current.items.isEmpty) {
      return const CenterMessage('暂无分类');
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: current.items.length,
      itemBuilder: (context, index) {
        final category = current.items[index];
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                InkWell(
                  onTap: category.children.isEmpty
                      ? () => _open(category)
                      : null,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Text(category.name,
                        style: Theme.of(context).textTheme.titleMedium),
                  ),
                ),
                for (final child in category.children)
                  InkWell(
                    onTap: () => _open(child),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      child: SizedBox(
                        width: double.infinity,
                        child: Text(
                          child.name,
                          style: TextStyle(
                              color: Theme.of(context).colorScheme.primary),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
