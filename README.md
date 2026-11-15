# flutter_wandroid

基于 [玩安卓开放 API](https://www.wanandroid.com/blog/show/2) 的 Flutter 客户端，使用 Material 3 + `provider`，对照同仓库作者维护的原生 Jetpack Compose 版 `wandroid` 实现。

## 功能

- **首页**：Banner、置顶文章、最新文章，以及分页文章流
- **体系**：知识树分类 → 分类下的分页文章
- **项目**：项目分类 → 分类文章、最新项目
- **我的**：登录 / 注册、收藏与取消收藏、我的分享、积分与排名、退出登录
- **搜索**：热词、关键词分页结果
- **导航**：常用站点分组
- 文章外链通过系统浏览器打开，仅放行 `http` / `https`

共覆盖玩安卓开放 API 的 20 个端点，含 `page_size=20` 分页、POST 表单登录注册、Cookie 登录态、`errorCode` 与 `-1001` 登录失效处理。

相对原生版增加了：Cookie 持久化（重启不掉登录）、标准 `Navigator` 子页面导航、分页并发防串（`token`）、首页 extras 并发请求。

## 目录结构

```
lib/
├── main.dart                  应用入口、MaterialApp 与 Provider 注入
├── data/
│   ├── models.dart            数据模型、ListKey / ListState、ApiException
│   ├── wan_repository.dart    dart:io HttpClient 网络层、Cookie、20 个 API
│   └── native_bridge.dart     MethodChannel：外链打开与 KV 持久化
├── state/
│   └── app_state.dart        ChangeNotifier：分页缓存、登录、收藏、错误提示
└── ui/                        应用壳、文章列表、分类、导航、搜索、我的、登录
android/app/src/main/kotlin/…/MainActivity.kt   原生桥接实现（Android）
```

## 环境要求

| 组件 | 版本 |
| --- | --- |
| Flutter / Dart | 3.32.6 / 3.8.1（`pubspec.yaml` 约束 `>=3.8.0 <4.0.0`） |
| JDK | 17+（Gradle 8.12 / AGP 8.7.3） |
| Gradle | 8.12（wrapper 指向华为云镜像） |
| Android SDK | platform 35、build-tools 35.0.0、NDK、CMake 3.22.1 |
| 最低系统 | `minSdk` 由 Flutter 插件决定，实测 Android 10 可运行 |

依赖只有纯 Dart 的 `provider`。外链打开和登录态持久化通过 `MainActivity.kt` 里的 `MethodChannel` 实现，**不依赖任何平台插件**，因此不需要 `shared_preferences` / `url_launcher` 及其带来的 NDK 27、build-tools 34 要求。

### 构建

```bash
flutter pub get
flutter build apk --debug
# 或连接真机后
flutter run -d <device-id>
```

首次构建前请确认 `JAVA_HOME` 指向 JDK 17；若本机默认是更高版本 JDK，可取消 `android/gradle.properties` 中 `org.gradle.java.home` 的注释并改为自己的路径。

`android/app/build.gradle.kts` 中显式指定了 `buildToolsVersion = "35.0.0"` 和 `ndkVersion = "21.1.6352462"`，这是为适配本机已安装的 SDK 组件。如果你的 SDK 是标准新版本（含 NDK 26/27、build-tools 34），可删除这两行让 AGP 使用默认值。

`android/local.properties` 含本机 SDK 绝对路径，已被 `.gitignore` 排除，请在本机由 Flutter 自动生成。

## 已知限制

- release 构建仍使用 debug 签名，正式发布前需配置自己的 keystore 与 `signingConfig`
- 原生桥接目前只有 Android 实现，iOS 需补 Swift 侧
- 网络层无重试、无离线缓存；UI 文案硬编码在 Dart 中，未做国际化
- 登录、收藏、积分等接口需要真实玩安卓账号才能端到端验证

## API 说明

所有请求发往 `https://wanandroid.com`，本项目为第三方客户端，与玩安卓官方无关。
