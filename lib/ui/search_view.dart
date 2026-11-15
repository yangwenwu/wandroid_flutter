import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/models.dart';
import '../state/app_state.dart';
import 'article_list.dart';

/// 搜索页：热词 + 关键词结果列表。
class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final TextEditingController _controller = TextEditingController();
  String _submitted = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(context.read<AppState>().loadHotKeys());
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit(String value) {
    final keyword = value.trim();
    if (keyword.isEmpty) return;
    _controller.text = keyword;
    setState(() => _submitted = keyword);
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();

    return Scaffold(
      appBar: AppBar(title: const Text('搜索')),
      body: Column(
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: TextField(
                    controller: _controller,
                    textInputAction: TextInputAction.search,
                    onSubmitted: _submit,
                    decoration: const InputDecoration(
                      labelText: '搜索关键词',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  onPressed: () => _submit(_controller.text),
                  child: const Text('搜索'),
                ),
              ],
            ),
          ),
          Expanded(
            child: _submitted.isEmpty
                ? _hotKeysView(context, appState)
                : ArticleListView(
                    key: ValueKey<String>('search:$_submitted'),
                    listKey: ListKey(ListKind.search, query: _submitted),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _hotKeysView(BuildContext context, AppState appState) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text('搜索热词', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 12),
          if (appState.hotKeysError != null)
            TextButton(
              onPressed: () => unawaited(appState.loadHotKeys()),
              child: Text('热词加载失败：${appState.hotKeysError}，点击重试'),
            ),
          if (appState.hotKeys.isEmpty && appState.hotKeysError == null)
            const Padding(
              padding: EdgeInsets.all(12),
              child: Text('正在加载热词…'),
            ),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: <Widget>[
              for (final word in appState.hotKeys)
                ActionChip(
                  label: Text(word),
                  onPressed: () => _submit(word),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
