import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/models.dart';
import '../state/app_state.dart';
import 'common.dart';

/// 通用文章分页列表。首页会额外插入推荐 Banner、置顶文章与「最新文章」分隔。
class ArticleListView extends StatefulWidget {
  final ListKey listKey;
  final bool home;

  const ArticleListView({
    super.key,
    required this.listKey,
    this.home = false,
  });

  @override
  State<ArticleListView> createState() => _ArticleListViewState();
}

class _ArticleListViewState extends State<ArticleListView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<AppState>().ensureList(widget.listKey);
    });
  }

  @override
  void didUpdateWidget(ArticleListView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.listKey != widget.listKey) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) context.read<AppState>().ensureList(widget.listKey);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final list = appState.state(widget.listKey);
    final slivers = <Widget>[
      SliverToBoxAdapter(child: _refreshRow(appState, list)),
    ];

    if (widget.home) {
      if (appState.homeExtrasError != null) {
        slivers.add(SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Text(
              'Banner 或置顶文章加载失败，可点击刷新重试',
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
        ));
      }
      if (appState.banners.isNotEmpty) {
        slivers.add(const SliverToBoxAdapter(child: _SectionTitle('推荐')));
        slivers.add(SliverList(
          delegate: SliverChildBuilderDelegate(
            (context, index) {
              final banner = appState.banners[index];
              return ListTile(
                title: Text(banner.title, maxLines: 2, overflow: TextOverflow.ellipsis),
                textColor: Theme.of(context).colorScheme.primary,
                onTap: () => unawaited(openExternal(context, banner.url)),
              );
            },
            childCount: appState.banners.length,
          ),
        ));
      }
      if (appState.top.isNotEmpty) {
        slivers.add(const SliverToBoxAdapter(child: _SectionTitle('置顶文章')));
        slivers.add(SliverList(
          delegate: SliverChildBuilderDelegate(
            (context, index) => ArticleCard(
              article: appState.top[index],
              favoritePage: false,
              onOpen: () => unawaited(
                  openExternal(context, appState.top[index].link)),
              onToggle: () => unawaited(appState.toggle(appState.top[index],
                  favoritePage: false)),
            ),
            childCount: appState.top.length,
          ),
        ));
        slivers.add(const SliverToBoxAdapter(child: _SectionTitle('最新文章')));
      }
    }

    slivers.add(SliverList(
      delegate: SliverChildBuilderDelegate(
        (context, index) {
          final article = list.items[index];
          final favoritePage = widget.listKey.kind == ListKind.favorites;
          return ArticleCard(
            article: article,
            favoritePage: favoritePage,
            onOpen: () => unawaited(openExternal(context, article.link)),
            onToggle: () =>
                unawaited(appState.toggle(article, favoritePage: favoritePage)),
          );
        },
        childCount: list.items.length,
      ),
    ));
    slivers.add(SliverToBoxAdapter(child: _footer(context, appState, list)));

    return CustomScrollView(slivers: slivers);
  }

  Widget _refreshRow(AppState appState, ListState list) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: <Widget>[
          TextButton.icon(
            onPressed: list.loading
                ? null
                : () {
                    if (widget.home) {
                      unawaited(appState.refreshHome());
                    } else {
                      unawaited(appState.load(widget.listKey, refresh: true));
                    }
                  },
            icon: const Icon(Icons.refresh, size: 18),
            label: const Text('刷新'),
          ),
        ],
      ),
    );
  }

  Widget _footer(BuildContext context, AppState appState, ListState list) {
    if (list.loading) {
      return const Padding(
        padding: EdgeInsets.all(16),
        child: Center(child: Text('加载中…')),
      );
    }
    if (list.error != null) {
      return Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: <Widget>[
            Text(list.error!,
                textAlign: TextAlign.center,
                style: TextStyle(color: Theme.of(context).colorScheme.error)),
            TextButton(
              onPressed: () => unawaited(
                  appState.load(widget.listKey, refresh: list.refreshing)),
              child: const Text('重试'),
            ),
          ],
        ),
      );
    }
    if (list.items.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(24),
        child: Center(child: Text('暂无文章')),
      );
    }
    if (list.over) {
      return const Padding(
        padding: EdgeInsets.all(16),
        child: Center(child: Text('没有更多了')),
      );
    }
    return Padding(
      padding: const EdgeInsets.all(8),
      child: Center(
        child: TextButton(
          onPressed: () => unawaited(appState.load(widget.listKey)),
          child: const Text('加载更多'),
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String text;

  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Text(text, style: Theme.of(context).textTheme.titleMedium),
    );
  }
}

class ArticleCard extends StatelessWidget {
  final Article article;
  final bool favoritePage;
  final VoidCallback onOpen;
  final VoidCallback onToggle;

  const ArticleCard({
    super.key,
    required this.article,
    required this.favoritePage,
    required this.onOpen,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    final meta = <String>[article.author, article.category, article.date]
        .where((part) => part.isNotEmpty)
        .join(' · ');
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
      child: InkWell(
        onTap: onOpen,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                article.title,
                style: Theme.of(context).textTheme.titleMedium,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 8),
              Text(meta, style: Theme.of(context).textTheme.bodySmall),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: onToggle,
                  child: Text(
                    (favoritePage || article.collected) ? '取消收藏' : '收藏',
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
