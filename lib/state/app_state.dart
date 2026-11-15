import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/models.dart';
import '../data/wan_repository.dart';

/// 把各种异常统一转成给用户看的中文提示。
String errorMessage(Object error) {
  if (error is ApiException) return error.message;
  final text = error.toString().replaceFirst(
        RegExp(r'^(Exception|FormatException|SocketException|HttpException|'
            r'HandshakeException|TimeoutException|TypeError|BadCertificateException)'
            r'[(:=]\s*'),
        '',
      );
  return text.isEmpty ? '请求失败，请重试' : text;
}

/// 对照原生版 `AppViewModel.kt`：一个 ChangeNotifier 承载全部页面状态。
class AppState extends ChangeNotifier {
  AppState(this.repo);

  final WanRepository repo;

  Map<ListKey, ListState> _lists = <ListKey, ListState>{};
  Map<ListKey, ListState> get lists => _lists;

  /// 每次加载自增，防止「刷新」与「加载更多」并发时旧结果覆盖新结果。
  final Map<ListKey, int> _tokens = <ListKey, int>{};

  CategoriesState _tree = const CategoriesState();
  CategoriesState get tree => _tree;

  CategoriesState _projects = const CategoriesState();
  CategoriesState get projects => _projects;

  List<NavigationGroup> _navigation = const <NavigationGroup>[];
  List<NavigationGroup> get navigation => _navigation;
  bool _navigationLoading = false;
  bool get navigationLoading => _navigationLoading;
  String? _navigationError;
  String? get navigationError => _navigationError;

  List<String> _hotKeys = const <String>[];
  List<String> get hotKeys => _hotKeys;
  String? _hotKeysError;
  String? get hotKeysError => _hotKeysError;

  List<WanBanner> _banners = const <WanBanner>[];
  List<WanBanner> get banners => _banners;
  List<Article> _top = const <Article>[];
  List<Article> get top => _top;
  String? _homeExtrasError;
  String? get homeExtrasError => _homeExtrasError;

  Profile? _profile;
  Profile? get profile => _profile;
  bool _authBusy = false;
  bool get authBusy => _authBusy;
  String? _authError;
  String? get authError => _authError;
  String? _notice;
  String? get notice => _notice;

  final Set<int> _updating = <int>{};

  /// 启动时加载首页/体系/项目，并在 Cookie 仍存在时恢复登录态。
  Future<void> bootstrap() async {
    final homeFuture = refreshHome();
    unawaited(loadTree());
    unawaited(loadProjects());
    await homeFuture;
    if (repo.hasCookie) {
      try {
        _profile = await repo.profile();
        notifyListeners();
      } on Object {
        await repo.clearCookies();
      }
    }
  }

  ListState state(ListKey key) =>
      _lists[key] ?? ListState(nextPage: key.firstPage);

  void _setList(ListKey key, ListState value) {
    _lists = <ListKey, ListState>{..._lists, key: value};
    notifyListeners();
  }

  void ensureList(ListKey key) {
    if (!_lists.containsKey(key)) {
      unawaited(load(key, refresh: true));
    }
  }

  Future<void> load(ListKey key, {bool refresh = false}) async {
    final previous = state(key);
    if (!refresh && (previous.loading || previous.over)) return;

    final token = (_tokens[key] ?? 0) + 1;
    _tokens[key] = token;
    final page = refresh ? key.firstPage : previous.nextPage;
    _setList(key, ListState(
      items: previous.items,
      loading: true,
      refreshing: refresh,
      over: refresh ? false : previous.over,
      nextPage: previous.nextPage,
    ));

    try {
      final ArticlePage result;
      switch (key.kind) {
        case ListKind.home:
          result = await repo.home(page);
        case ListKind.category:
          result = await repo.categoryArticles(key.id, page);
        case ListKind.project:
          result = await repo.projectArticles(key.id, page);
        case ListKind.latestProject:
          result = await repo.latestProjects(page);
        case ListKind.search:
          result = await repo.search(key.query, page);
        case ListKind.favorites:
          result = await repo.favorites(page);
        case ListKind.shares:
          result = await repo.shares(page);
      }
      if (_tokens[key] != token) return;
      final current = state(key);
      _setList(key, ListState(
        items: refresh
            ? result.articles
            : <Article>[...current.items, ...result.articles],
        loading: false,
        refreshing: false,
        over: result.over,
        nextPage: page + 1,
      ));
    } on Object catch (error) {
      if (_tokens[key] != token) return;
      if (error is ApiException && error.code == -1001) _clearAuthState();
      final current = state(key);
      _setList(key, ListState(
        items: current.items,
        loading: false,
        refreshing: current.refreshing,
        error: errorMessage(error),
        over: current.over,
        nextPage: current.nextPage,
      ));
    }
  }

  Future<void> refreshHome() async {
    final listFuture = load(const ListKey(ListKind.home), refresh: true);
    _homeExtrasError = null;
    notifyListeners();
    final bannersFuture = repo.banners();
    final topFuture = repo.top();
    try {
      final results = await Future.wait<dynamic>(<Future<dynamic>>[
        bannersFuture,
        topFuture,
      ]);
      _banners = results[0] as List<WanBanner>;
      _top = results[1] as List<Article>;
    } on Object catch (error) {
      _homeExtrasError = errorMessage(error);
    }
    notifyListeners();
    await listFuture;
  }

  Future<void> loadTree() async {
    if (_tree.loading) return;
    _tree = const CategoriesState(loading: true);
    notifyListeners();
    try {
      _tree = CategoriesState(items: await repo.tree());
    } on Object catch (error) {
      _tree = CategoriesState(error: errorMessage(error));
    }
    notifyListeners();
  }

  Future<void> loadProjects() async {
    if (_projects.loading) return;
    _projects = const CategoriesState(loading: true);
    notifyListeners();
    try {
      _projects = CategoriesState(items: await repo.projects());
    } on Object catch (error) {
      _projects = CategoriesState(error: errorMessage(error));
    }
    notifyListeners();
  }

  Future<void> loadNavigation() async {
    if (_navigationLoading) return;
    _navigationLoading = true;
    _navigationError = null;
    notifyListeners();
    try {
      _navigation = await repo.navigation();
    } on Object catch (error) {
      _navigationError = errorMessage(error);
    } finally {
      _navigationLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadHotKeys() async {
    _hotKeysError = null;
    notifyListeners();
    try {
      _hotKeys = await repo.hotKeys();
    } on Object catch (error) {
      _hotKeysError = errorMessage(error);
    }
    notifyListeners();
  }

  /// 返回是否登录成功，由页面决定是否需要关闭。
  Future<bool> authenticate(String user, String password, String? repeat) async {
    if (_authBusy) return false;
    final name = user.trim();
    if (name.isEmpty ||
        password.isEmpty ||
        (repeat != null && password != repeat)) {
      _authError = '请填写账号、密码，并确认两次密码一致';
      notifyListeners();
      return false;
    }
    _authBusy = true;
    _authError = null;
    notifyListeners();
    try {
      if (repeat == null) {
        await repo.login(name, password);
      } else {
        await repo.register(name, password, repeat);
        await repo.login(name, password);
      }
      _profile = await repo.profile();
      _lists = Map<ListKey, ListState>.from(_lists)
        ..remove(const ListKey(ListKind.favorites));
      _refreshLoadedLists();
      notifyListeners();
      return true;
    } on Object catch (error) {
      _authError = errorMessage(error);
      notifyListeners();
      return false;
    } finally {
      _authBusy = false;
      notifyListeners();
    }
  }

  Future<void> logout() async {
    if (_authBusy) return;
    _authBusy = true;
    notifyListeners();
    try {
      await repo.logout();
    } on Object catch (error) {
      _notice = errorMessage(error);
    } finally {
      _profile = null;
      _clearAuthState();
      _refreshLoadedLists();
      _authBusy = false;
      notifyListeners();
    }
  }

  Future<void> toggle(Article article, {required bool favoritePage}) async {
    if (_profile == null) {
      _notice = '请先登录';
      notifyListeners();
      return;
    }
    if (!_updating.add(article.id)) return;
    try {
      if (favoritePage) {
        await repo.removeFavorite(article.id, article.originId);
      } else if (article.collected) {
        await repo.uncollect(article.id);
      } else {
        await repo.collect(article.id);
      }
      // 以服务端返回为准，刷新所有已加载列表里的收藏状态与 id。
      _refreshLoadedLists();
      _notice = (favoritePage || article.collected) ? '已取消收藏' : '收藏成功';
    } on Object catch (error) {
      if (error is ApiException && error.code == -1001) _clearAuthState();
      _notice = errorMessage(error);
    } finally {
      _updating.remove(article.id);
      notifyListeners();
    }
  }

  void _refreshLoadedLists() {
    for (final key in List<ListKey>.from(_lists.keys)) {
      unawaited(load(key, refresh: true));
    }
  }

  void _clearAuthState() {
    _profile = null;
    _lists = Map<ListKey, ListState>.from(_lists)
      ..remove(const ListKey(ListKind.favorites))
      ..remove(const ListKey(ListKind.shares));
  }

  void clearNotice() {
    _notice = null;
    notifyListeners();
  }

  void clearAuthError() {
    _authError = null;
    notifyListeners();
  }
}
