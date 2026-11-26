<div align="center">

<img src="assets/icon.png" width="96" height="96" alt="Xremby Logo" />

# Xremby android

**面向 Android 的现代 Flutter Emby 媒体客户端 — 为流畅播放、弱网恢复、弹幕交互与多端体验而打造**

[![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?logo=flutter&logoColor=white)](https://flutter.dev)
[![Dart](https://img.shields.io/badge/Dart-%5E3.10.1-0175C2?logo=dart&logoColor=white)](https://dart.dev)
[![Android](https://img.shields.io/badge/Android-API%2024%2B-3DDC84?logo=android&logoColor=white)](https://developer.android.com)
[![Version](https://img.shields.io/badge/Version-v1.3.5-5856D6)](https://github.com/1359965050/xremby-android/releases)

</div>

---

## ✨ 核心特性

- **🎬 专业级视频播放体验**
  - 基于 `media_kit` (`libmpv`) 内核，支持硬解切换与常用视频/音频封装格式。
  - **Stats for Nerds 实时监控**：支持查看实时分辨率、编码格式、硬解模式（`hwdec-current`）、缓冲时长、实时下载速率与丢帧统计。
  - **手势与防误触增强**：支持左右滑快进/快退（可自定义步长）、上下滑亮度/音量调节、长按倍速播放松手恢复、屏幕锁定提示气泡及画面比例（填充 / 拉伸 / 16:9 / 原始比例）自动记忆。
  - **画中画（PiP）**：通过原生通道 `com.xianren.xremby/pip` 统一接管画中画状态同步与切出控制。

- **💬 智能弹幕与跨集偏好记忆**
  - **跨集轨道继承**：结合 `seriesId` 与持久化表（`PlayerPersist`），切集或续播时自动继承上一集选定的音轨语言、字幕轨道以及弹幕源与剧集偏移。
  - **外挂字幕挂载**：支持从 Emby 远端字幕流切换，或直接选择手机本地 `.ass` / `.srt` / `.vtt` 文件加载字幕。
  - **弹幕渲染与配置**：集成 `ns_danmaku`，支持多弹幕源匹配、手动搜片绑定、字号 / 透明度 / 速度 / 显示区域与描边自定义。

- **🎧 真机后台播放与 DLNA 投屏**
  - 打通 `audio_service`、`audio_session` 与 Android `VideoForegroundService`，支持切换后台继续听声、锁屏媒体控制卡片与上下集切换。
  - 集成 `dlna_dart`，支持局域网真实 DLNA 投屏设备发现与远程播放控制。

- **🌐 弱网自愈与离线进度同步**
  - 监听系统网络状态变化（如 Wi-Fi 切换或短暂断网），播放起播卡顿或切网时自动带进度刷新重连并恢复播放。
  - 本地 `Drift` (SQLite) 缓存与 `SyncManager` 队列支持离线记录播放进度，网络恢复后自动回传至 Emby 服务器。

- **🔄 应用内更新与多镜像源回退**
  - 支持直接检测 GitHub Releases 并按设备 ABI（`arm64-v8a` / `armeabi-v7a` / `universal`）挑选最优 APK。
  - 内置多镜像源代理 + GitHub 直连兜底策略，API 受限时自动回退 Releases Atom / 资产页解析；支持节点偏好记忆、下载中节点顺延重试与 `CancelToken` 取消。

- **🔒 安全与隐私设计**
  - 服务器凭证与 Access Token 使用 `flutter_secure_storage` 加密保存。
  - 统一日志与错误上报脱敏（`LogService.sanitize`），自动掩码 `api_key`、`token`、`Authorization`、密码及私服地址；未配置 Sentry DSN 时自动跳过原生初始化，不在本地生成多余调试文件。

---

## 🛠️ 技术栈

| 类别 | 核心依赖与方案 |
| :--- | :--- |
| **框架与语言** | Flutter / Dart `^3.10.1` |
| **状态管理与 DI** | `flutter_bloc`、`provider`、`get_it`、`rxdart` |
| **媒体内核** | `media_kit`、`media_kit_video`、`ns_danmaku` |
| **后台与硬件控制** | `audio_service`、`just_audio`、`audio_session`、`screen_brightness`、`flutter_volume_controller`、`wakelock_plus` |
| **网络与投屏** | `dio`、`dio_http2_adapter`、`connectivity_plus`、`dlna_dart` |
| **本地持久化与缓存** | `drift`、`sqlite3`、`shared_preferences`、`flutter_secure_storage`、`cached_network_image` |
| **多语言与 UI** | `flutter_localizations`（中文 / English）、iOS 风格设置交互、深浅色与自定义主题色 |

---

## 📁 项目结构

```text
xremby-android/
├── android/                  # Android 原生工程（MainActivity 通道、权限与后台服务）
├── assets/                   # 应用图标、图片与内置字体（Inter / Roboto 等）
├── integration_test/         # 端到端集成测试
├── lib/
│   ├── core/                 # DI、路由、网络栈（拦截器/缓存/重试）、PiP/网络/更新服务、错误与安全
│   ├── data/                 # DTO、Mappers、Emby/TMDB 数据源、Drift 数据库、认证与仓库层
│   ├── features/             # 业务模块（home/library/details/player/danmu/cast/search/server/records/settings）
│   ├── l10n/                 # 多语言 ARB 与自动生成的本地化代码
│   ├── shared/               # 公共 UI 组件、弹窗、主题管理与脱敏日志工具
│   ├── ui/                   # 移动端根框架与路由导航页面
│   └── main.dart             # 应用入口与全局日志/异常捕获 Zone
├── scripts/                  # Android 调试（ADB/模拟器）与构建校验脚本
├── test/                     # 单元测试与 Widget 结构/交互测试
└── pubspec.yaml              # 依赖清单与资源声明
```

---

## 🚀 快速开始

### 环境要求

- **Flutter SDK**: 稳定版（匹配 Dart `^3.10.1`）
- **Android SDK**: `minSdk 24`（Android 7.0+），Java 17
- **可选代理（仅本机网络需要时）**：如需为 Gradle 配置本机代理，建议写在用户目录 `~/.gradle/gradle.properties`，避免污染仓库配置。

### 1. 安装依赖与生成代码

```bash
flutter pub get
flutter gen-l10n
dart run build_runner build --delete-conflicting-outputs
```

### 2. 运行与构建

> **可选 TMDB 密钥注入**：项目默认不内置硬编码 TMDB API Key。如需启用 TMDB 辅助名称匹配，可在运行或构建时通过 `--dart-define` 传入：

```bash
# 调试运行
flutter run --dart-define=TMDB_API_KEY=你的TMDB_KEY

# 构建按 ABI 分包的 Release APK（推荐，适配应用内更新按架构匹配）
flutter build apk --release --split-per-abi --dart-define=TMDB_API_KEY=你的TMDB_KEY
```

---

## 🧪 代码检查与测试

```bash
# 静态代码检查
flutter analyze

# 运行全部单元测试与 Widget 测试
flutter test

# 或运行仓库完整完整性校验脚本（Windows PowerShell）
.\scripts\verify_integrity.ps1
```

---

## 🤝 贡献与仓库规范

- 提交代码前请确保 `flutter analyze` 无 Warning / Error，`flutter test` 全部通过。
- 请勿在源码或脚本中提交任何个人 API Key、证书文件（`.crt` / `.0` / `.jks` / `key.properties`）或本地绝对路径。

<div align="center">
  <sub>Built with Flutter & media_kit</sub>
</div>
