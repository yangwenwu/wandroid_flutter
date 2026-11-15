package com.example.flutter_wandroid

import android.content.Context
import android.content.Intent
import android.net.Uri
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/**
 * 轻量原生桥接：用系统浏览器打开外链 + 用 SharedPreferences 持久化登录 Cookie。
 * 目的：不引入 url_launcher / shared_preferences 这类 Android 插件，避免本机
 * Android SDK 缺少 build-tools 34 / NDK 27 时构建失败。
 */
class MainActivity : FlutterActivity() {
    companion object {
        private const val CHANNEL = "com.example.flutter_wandroid/native"
        private const val PREFS = "flutter_wandroid_prefs"
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val prefs = getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "openUrl" -> {
                        val url = call.argument<String>("url")
                        if (url.isNullOrEmpty()) {
                            result.success(false)
                        } else {
                            try {
                                val intent = Intent(Intent.ACTION_VIEW, Uri.parse(url))
                                intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                                startActivity(intent)
                                result.success(true)
                            } catch (e: Exception) {
                                result.success(false)
                            }
                        }
                    }
                    "getString" -> {
                        val key = call.argument<String>("key")
                        result.success(if (key == null) null else prefs.getString(key, null))
                    }
                    "setString" -> {
                        val key = call.argument<String>("key")
                        val value = call.argument<String>("value")
                        if (key == null || value == null) {
                            result.success(false)
                        } else {
                            prefs.edit().putString(key, value).apply()
                            result.success(true)
                        }
                    }
                    "remove" -> {
                        val key = call.argument<String>("key")
                        if (key != null) prefs.edit().remove(key).apply()
                        result.success(true)
                    }
                    else -> result.notImplemented()
                }
            }
    }
}
