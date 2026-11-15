// 玩安卓开放 API 的数据模型。
// 与原生版 `data/WanRepository.kt` 中的 data class / AppViewModel.kt 的
// ListKind、ListKey、ListState 一一对应。

enum ListKind {
  home,
  category,
  project,
  latestProject,
  search,
  favorites,
  shares,
}

class Article {
  final int id;
  final int originId;
  final String title;
  final String link;
  final String author;
  final String date;
  final String category;
  final bool collected;

  const Article({
    required this.id,
    required this.originId,
    required this.title,
    required this.link,
    required this.author,
    required this.date,
    required this.category,
    required this.collected,
  });
}

class WanCategory {
  final int id;
  final String name;
  final List<WanCategory> children;

  const WanCategory({
    required this.id,
    required this.name,
    this.children = const <WanCategory>[],
  });
}

class WanBanner {
  final String title;
  final String url;

  const WanBanner({required this.title, required this.url});
}

class NavigationGroup {
  final String name;
  final List<Article> articles;

  const NavigationGroup({required this.name, required this.articles});
}

class ArticlePage {
  final List<Article> articles;
  final bool over;

  const ArticlePage({required this.articles, required this.over});
}

class Profile {
  final String name;
  final String coins;
  final String rank;

  const Profile({required this.name, required this.coins, required this.rank});
}

/// 玩安卓业务错误码，例如 -1001 表示登录态失效。
class ApiException implements Exception {
  final int code;
  final String message;

  const ApiException(this.code, this.message);

  @override
  String toString() => 'ApiException($code): $message';
}

/// 列表缓存键。同一类列表（首页 / 某个分类 / 某次搜索）共享分页状态。
class ListKey {
  final ListKind kind;
  final int id;
  final String query;

  const ListKey(this.kind, {this.id = 0, this.query = ''});

  /// 玩安卓的「项目」和「我的分享」接口页码从 1 开始，其余从 0 开始。
  int get firstPage =>
      (kind == ListKind.project || kind == ListKind.shares) ? 1 : 0;

  @override
  bool operator ==(Object other) =>
      other is ListKey &&
      other.kind == kind &&
      other.id == id &&
      other.query == query;

  @override
  int get hashCode => Object.hash(kind, id, query);

  @override
  String toString() => 'ListKey(${kind.name}, $id, "$query")';
}

class ListState {
  final List<Article> items;
  final bool loading;
  final String? error;
  final bool over;
  final int nextPage;
  final bool refreshing;

  const ListState({
    this.items = const <Article>[],
    this.loading = false,
    this.error,
    this.over = false,
    this.nextPage = 0,
    this.refreshing = false,
  });
}

class CategoriesState {
  final List<WanCategory> items;
  final bool loading;
  final String? error;

  const CategoriesState({
    this.items = const <WanCategory>[],
    this.loading = false,
    this.error,
  });
}
