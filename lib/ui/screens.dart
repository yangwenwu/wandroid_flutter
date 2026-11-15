import 'package:flutter/material.dart';

import '../data/models.dart';
import 'article_list.dart';

/// 带 AppBar 的文章列表子页面（分类文章 / 项目文章 / 收藏 / 分享 / 最新项目）。
class ArticleListScreen extends StatelessWidget {
  final ListKey listKey;
  final String title;

  const ArticleListScreen({
    super.key,
    required this.listKey,
    required this.title,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: ArticleListView(listKey: listKey),
    );
  }
}
