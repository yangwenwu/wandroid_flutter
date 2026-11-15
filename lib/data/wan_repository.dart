import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'models.dart';
import 'native_bridge.dart';

/// 把玩安卓接口里常见的 HTML 标签与实体转成纯文本。
/// 原生版用 `Html.fromHtml`，Dart 侧没有等价 API，这里覆盖接口实际出现的实体。
String plainText(String input) {
  var s = input.replaceAll(RegExp(r'<[^>]*>'), '');
  const entities = <String, String>{
    '&amp;': '&',
    '&lt;': '<',
    '&gt;': '>',
    '&quot;': '"',
    '&apos;': "'",
    '&#39;': "'",
    '&nbsp;': ' ',
    '&ensp;': ' ',
    '&emsp;': ' ',
    '&mdash;': '—',
    '&ndash;': '–',
    '&ldquo;': '“',
    '&rdquo;': '”',
    '&lsquo;': '‘',
    '&rsquo;': '’',
    '&hellip;': '…',
    '&middot;': '·',
  };
  entities.forEach((key, value) => s = s.replaceAll(key, value));
  s = s.replaceAllMapped(RegExp(r'&#x([0-9a-fA-F]+);'),
      (m) => String.fromCharCode(int.parse(m[1]!, radix: 16)));
  s = s.replaceAllMapped(RegExp(r'&#(\d+);'),
      (m) => String.fromCharCode(int.parse(m[1]!)));
  return s.trim();
}

Map<String, dynamic> _asMap(dynamic value) {
  if (value is Map<String, dynamic>) return value;
  if (value is Map) {
    return value.map((k, v) => MapEntry(k.toString(), v));
  }
  return <String, dynamic>{};
}

List<dynamic> _asList(dynamic value) => value is List ? value : const <dynamic>[];

String _text(Map<String, dynamic> json, String key) {
  final value = json[key];
  return value == null ? '' : value.toString();
}

int _asInt(dynamic value, [int fallback = 0]) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value) ?? fallback;
  return fallback;
}

bool _asBool(dynamic value, [bool fallback = false]) {
  if (value == null) return fallback;
  if (value is bool) return value;
  if (value is num) return value != 0;
  if (value is String) return value == 'true' || value == '1';
  return fallback;
}

/// 玩安卓 API 客户端。对照原生版 `WanRepository.kt` 的 20 个方法实现。
///
/// 与原生版的差别：Cookie 用 SharedPreferences 持久化，重启后登录态不丢失。
class WanRepository {
  static const String base = 'https://wanandroid.com/';
  static const String _cookieKey = 'wanandroid_cookie';
  static const Duration _timeout = Duration(seconds: 15);

  final Map<String, String> _cookies = <String, String>{};

  bool get hasCookie => _cookies.isNotEmpty;

  Future<void> init() async {
    final raw = await NativeBridge.getString(_cookieKey);
    if (raw == null || raw.isEmpty) return;
    for (final part in raw.split(';')) {
      final pair = part.trim();
      final index = pair.indexOf('=');
      if (index > 0) {
        _cookies[pair.substring(0, index)] = pair.substring(index + 1);
      }
    }
  }

  String get _cookieHeader =>
      _cookies.entries.map((e) => '${e.key}=${e.value}').join('; ');

  Future<void> _saveCookies() =>
      NativeBridge.setString(_cookieKey, _cookieHeader);

  Future<void> clearCookies() async {
    _cookies.clear();
    await NativeBridge.remove(_cookieKey);
  }

  Future<Map<String, dynamic>> _request(
    String path, {
    Map<String, String>? fields,
  }) async {
    final client = HttpClient()..connectionTimeout = _timeout;
    try {
      final uri = Uri.parse(base + path);
      final HttpClientRequest request;
      if (fields != null) {
        request = await client.postUrl(uri);
        request.headers.contentType =
            ContentType('application', 'x-www-form-urlencoded', charset: 'utf-8');
        request.write(fields.entries
            .map((e) =>
                '${Uri.encodeComponent(e.key)}=${Uri.encodeComponent(e.value)}')
            .join('&'));
      } else {
        request = await client.getUrl(uri);
      }
      if (_cookies.isNotEmpty) {
        request.headers.add(HttpHeaders.cookieHeader, _cookieHeader);
      }

      final response = await request.close().timeout(_timeout);
      if (response.cookies.isNotEmpty) {
        for (final cookie in response.cookies) {
          if (cookie.value.isEmpty) {
            _cookies.remove(cookie.name);
          } else {
            _cookies[cookie.name] = cookie.value;
          }
        }
        await _saveCookies();
      }
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw Exception('网络请求失败（HTTP ${response.statusCode}）');
      }
      final body = await response.transform(utf8.decoder).join();
      final decoded = jsonDecode(body);
      if (decoded is! Map) {
        throw const FormatException('返回数据格式异常');
      }
      final json = _asMap(decoded);
      final code = _asInt(json['errorCode'], -1);
      if (code != 0) {
        final msg = _text(json, 'errorMsg');
        throw ApiException(code, msg.isEmpty ? '请求失败' : msg);
      }
      return json;
    } on SocketException {
      throw Exception('无法连接网络，请检查网络设置');
    } on TimeoutException {
      throw Exception('请求超时，请稍后重试');
    } on HandshakeException {
      throw Exception('HTTPS 连接失败');
    } finally {
      client.close();
    }
  }

  Article _article(dynamic raw) {
    final json = _asMap(raw);
    final author = _text(json, 'author').isNotEmpty
        ? _text(json, 'author')
        : (_text(json, 'shareUser').isNotEmpty
            ? _text(json, 'shareUser')
            : '佚名');
    final date = _text(json, 'niceDate').isNotEmpty
        ? _text(json, 'niceDate')
        : _text(json, 'niceShareDate');
    return Article(
      id: _asInt(json['id']),
      originId: _asInt(json['originId'], -1),
      title: plainText(_text(json, 'title')),
      link: _text(json, 'link'),
      author: plainText(author),
      date: date,
      category: plainText(_text(json, 'chapterName')),
      collected: _asBool(json['collect']),
    );
  }

  List<Article> _articles(dynamic raw) =>
      _asList(raw).map(_article).toList(growable: false);

  WanCategory _category(dynamic raw) {
    final json = _asMap(raw);
    return WanCategory(
      id: _asInt(json['id']),
      name: plainText(_text(json, 'name')),
      children: _asList(json['children'])
          .map(_category)
          .toList(growable: false),
    );
  }

  ArticlePage _page(Map<String, dynamic> json) {
    final data = _asMap(json['data']);
    return ArticlePage(
      articles: _articles(data['datas']),
      over: _asBool(data['over'], true),
    );
  }

  Future<ArticlePage> home(int page) async =>
      _page(await _request('article/list/$page/json?page_size=20'));

  Future<List<Article>> top() async =>
      _articles((await _request('article/top/json'))['data']);

  Future<List<WanBanner>> banners() async {
    final json = await _request('banner/json');
    return _asList(json['data']).map((raw) {
      final item = _asMap(raw);
      return WanBanner(
        title: plainText(_text(item, 'title')),
        url: _text(item, 'url'),
      );
    }).toList(growable: false);
  }

  Future<List<String>> hotKeys() async {
    final json = await _request('hotkey/json');
    return _asList(json['data'])
        .map((raw) => plainText(_text(_asMap(raw), 'name')))
        .where((word) => word.isNotEmpty)
        .toList(growable: false);
  }

  Future<List<WanCategory>> tree() async {
    final json = await _request('tree/json');
    return _asList(json['data']).map(_category).toList(growable: false);
  }

  Future<List<NavigationGroup>> navigation() async {
    final json = await _request('navi/json');
    return _asList(json['data']).map((raw) {
      final item = _asMap(raw);
      return NavigationGroup(
        name: plainText(_text(item, 'name')),
        articles: _articles(item['articles']),
      );
    }).toList(growable: false);
  }

  Future<List<WanCategory>> projects() async {
    final json = await _request('project/tree/json');
    return _asList(json['data']).map(_category).toList(growable: false);
  }

  Future<ArticlePage> categoryArticles(int id, int page) async => _page(
      await _request('article/list/$page/json?cid=$id&page_size=20'));

  Future<ArticlePage> projectArticles(int id, int page) async => _page(
      await _request('project/list/$page/json?cid=$id&page_size=20'));

  Future<ArticlePage> latestProjects(int page) async => _page(
      await _request('article/listproject/$page/json?page_size=20'));

  Future<ArticlePage> search(String query, int page) async => _page(
      await _request('article/query/$page/json?page_size=20',
          fields: <String, String>{'k': query}));

  Future<ArticlePage> favorites(int page) async =>
      _page(await _request('lg/collect/list/$page/json?page_size=20'));

  Future<ArticlePage> shares(int page) async => _page(
      await _request('user/lg/private_articles/$page/json?page_size=20'));

  Future<void> login(String user, String password) async {
    await _request('user/login',
        fields: <String, String>{'username': user, 'password': password});
  }

  Future<void> register(String user, String password, String repeat) async {
    await _request('user/register', fields: <String, String>{
      'username': user,
      'password': password,
      'repassword': repeat,
    });
  }

  Future<void> logout() async {
    try {
      await _request('user/logout/json');
    } finally {
      await clearCookies();
    }
  }

  Future<Profile> profile() async {
    final json = await _request('user/lg/userinfo/json');
    final data = _asMap(json['data']);
    final info = _asMap(data['userInfo']);
    final coin = _asMap(data['coinInfo']);
    final nickname = _text(info, 'nickname');
    return Profile(
      name: nickname.isNotEmpty ? nickname : _text(info, 'username'),
      coins: _text(coin, 'coinCount'),
      rank: _text(coin, 'rank'),
    );
  }

  Future<void> collect(int id) async {
    await _request('lg/collect/$id/json', fields: <String, String>{});
  }

  Future<void> uncollect(int id) async {
    await _request('lg/uncollect_originId/$id/json', fields: <String, String>{});
  }

  Future<void> removeFavorite(int id, int originId) async {
    await _request('lg/uncollect/$id/json',
        fields: <String, String>{'originId': originId.toString()});
  }
}
