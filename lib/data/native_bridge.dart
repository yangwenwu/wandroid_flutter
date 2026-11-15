import 'package:flutter/services.dart';

/// 轻量原生桥接，对应 Android 侧 `MainActivity.configureFlutterEngine`。
/// 不依赖第三方 Android 插件，因此不需要本机缺失的 build-tools / NDK 版本。
class NativeBridge {
  static const MethodChannel _channel =
      MethodChannel('com.example.flutter_wandroid/native');

  NativeBridge._();

  static Future<bool> openUrl(String url) async {
    try {
      final launched = await _channel.invokeMethod<bool>(
        'openUrl',
        <String, dynamic>{'url': url},
      );
      return launched ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  static Future<String?> getString(String key) async {
    try {
      return await _channel.invokeMethod<String>(
        'getString',
        <String, dynamic>{'key': key},
      );
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }

  static Future<void> setString(String key, String value) async {
    try {
      await _channel.invokeMethod<dynamic>(
        'setString',
        <String, dynamic>{'key': key, 'value': value},
      );
    } on PlatformException {
      // 存储不可用时退化为纯内存 Cookie。
    } on MissingPluginException {
      // 非 Android 平台无此通道。
    }
  }

  static Future<void> remove(String key) async {
    try {
      await _channel.invokeMethod<dynamic>(
        'remove',
        <String, dynamic>{'key': key},
      );
    } on PlatformException {
      // 忽略。
    } on MissingPluginException {
      // 忽略。
    }
  }
}
