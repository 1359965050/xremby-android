import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:dio/dio.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:xremby/core/di/service_locator.dart';
import 'package:xremby/l10n/app_localizations.dart';
import 'package:xremby/shared/modules/dialogs/update_dialog.dart';
import 'package:xremby/shared/utils/logger.dart';

/// 应用内更新源节点定义
class UpdateMirror {
  const UpdateMirror({
    required this.id,
    required this.name,
    required this.prefix,
  });

  final String id;
  final String name;
  final String prefix;

  bool get isDirect => prefix.isEmpty;

  /// 将原始 GitHub URL 映射为当前节点对应的地址，避免重复套壳多个镜像前缀
  String resolveUrl(String url) {
    final normalized = stripMirrorPrefix(url);
    if (isDirect) return normalized;
    if (!normalized.contains('github.com')) return normalized;
    return '$prefix$normalized';
  }

  /// 剥离已知镜像前缀，还原标准 GitHub URL
  static String stripMirrorPrefix(String url) {
    final ghIndex = url.indexOf('https://github.com/');
    if (ghIndex > 0) return url.substring(ghIndex);
    final apiIndex = url.indexOf('https://api.github.com/');
    if (apiIndex > 0) return url.substring(apiIndex);
    return url;
  }
}

class UpdateInfo {
  UpdateInfo({
    required this.hasUpdate,
    required this.latestVersion,
    required this.currentVersion,
    this.downloadUrl,
    this.releaseNotes,
    this.tagName,
    this.isApk = true,
    this.resolvedMirrorId,
    this.resolvedMirrorName,
  });

  final bool hasUpdate;
  final String latestVersion;
  final String currentVersion;
  final String? downloadUrl;
  final String? releaseNotes;
  final String? tagName;
  final bool isApk;
  final String? resolvedMirrorId;
  final String? resolvedMirrorName;
}

class UpdateService {
  UpdateService({
    Dio? dio,
    SharedPreferences? prefs,
    Future<String> Function()? currentVersionLoader,
    Future<List<String>> Function()? supportedAbisLoader,
    Future<Directory> Function()? tempDirLoader,
  }) : _dio =
           dio ??
           Dio(
             BaseOptions(
               connectTimeout: const Duration(seconds: 20),
               receiveTimeout: const Duration(seconds: 30),
             ),
           ),
       _prefsOverride = prefs,
       _currentVersionLoader = currentVersionLoader,
       _supportedAbisLoader = supportedAbisLoader,
       _tempDirLoader = tempDirLoader;

  static const String repoOwner = '1359965050';
  static const String repoName = 'xremby-android';
  static const String releasesLatestPageUrl =
      'https://github.com/$repoOwner/$repoName/releases/latest';
  static const String releasesApiUrl =
      'https://api.github.com/repos/$repoOwner/$repoName/releases/latest';
  static const String releasesAtomUrl =
      'https://github.com/$repoOwner/$repoName/releases.atom';

  static const String autoMirrorId = 'auto';
  static const String directMirrorId = 'direct';
  static const String _prefMirrorKey = 'update_preferred_mirror_id';
  static const String _lastWorkingMirrorKey = 'update_last_working_mirror_id';

  /// 内置更新源清单 (包含可用镜像代理与 GitHub 官方直连兜底)
  static const List<UpdateMirror> availableMirrors = [
    UpdateMirror(id: 'ghproxy_com', name: 'gh-proxy.com', prefix: 'https://gh-proxy.com/'),
    UpdateMirror(id: 'gh_llkk', name: 'gh.llkk.cc', prefix: 'https://gh.llkk.cc/'),
    UpdateMirror(id: 'chenc_dev', name: 'github.chenc.dev', prefix: 'https://github.chenc.dev/'),
    UpdateMirror(id: 'felicity', name: 'gh.felicity.ac.cn', prefix: 'https://gh.felicity.ac.cn/'),
    UpdateMirror(id: 'akaere', name: 'cdn.akaere.online', prefix: 'https://cdn.akaere.online/'),
    UpdateMirror(id: 'bugdey', name: 'gh.bugdey.us.kg', prefix: 'https://gh.bugdey.us.kg/'),
    UpdateMirror(id: 'chjina', name: 'gh.chjina.com', prefix: 'https://gh.chjina.com/'),
    UpdateMirror(id: 'sixyin', name: 'gh.sixyin.com', prefix: 'https://gh.sixyin.com/'),
    UpdateMirror(id: 'ednovas', name: 'github.ednovas.xyz', prefix: 'https://github.ednovas.xyz/'),
    UpdateMirror(id: directMirrorId, name: 'GitHub Direct', prefix: ''),
  ];

  /// 向后兼容历史常量
  static const List<String> githubMirrors = [
    'https://gh-proxy.com/',
    'https://gh.llkk.cc/',
    'https://github.chenc.dev/',
    'https://gh.felicity.ac.cn/',
    'https://cdn.akaere.online/',
    'https://gh.bugdey.us.kg/',
    'https://gh.chjina.com/',
    'https://gh.sixyin.com/',
    'https://github.ednovas.xyz/',
  ];

  final Dio _dio;
  final SharedPreferences? _prefsOverride;
  final Future<String> Function()? _currentVersionLoader;
  final Future<List<String>> Function()? _supportedAbisLoader;
  final Future<Directory> Function()? _tempDirLoader;

  DateTime? _lastCheckTime;
  String? _inMemoryPreferredMirrorId;
  String? _inMemoryLastWorkingMirrorId;

  SharedPreferences? get _prefs {
    if (_prefsOverride != null) return _prefsOverride;
    if (locator.isRegistered<SharedPreferences>()) {
      return locator<SharedPreferences>();
    }
    return null;
  }

  /// 当前用户选中的首选更新源 ID（`'auto'` 表示智能记忆 + 自动回退）
  String get preferredMirrorId =>
      _inMemoryPreferredMirrorId ??
      _prefs?.getString(_prefMirrorKey) ??
      autoMirrorId;

  /// 最近一次成功工作的节点 ID
  String? get lastWorkingMirrorId =>
      _inMemoryLastWorkingMirrorId ?? _prefs?.getString(_lastWorkingMirrorKey);

  /// 设置并持久化首选更新源
  Future<void> setPreferredMirror(String mirrorId) async {
    final isKnown =
        mirrorId == autoMirrorId ||
        availableMirrors.any((m) => m.id == mirrorId);
    final normalized = isKnown ? mirrorId : autoMirrorId;
    _inMemoryPreferredMirrorId = normalized;
    await _prefs?.setString(_prefMirrorKey, normalized);
  }

  Future<void> _recordWorkingMirror(String mirrorId) async {
    _inMemoryLastWorkingMirrorId = mirrorId;
    await _prefs?.setString(_lastWorkingMirrorKey, mirrorId);
  }

  /// 构建本次请求的有序候选节点链（首选 / 记忆成功源置顶，其余含直连按序自动回退）
  List<UpdateMirror> buildCandidateMirrors() {
    final ordered = <UpdateMirror>[];
    void addById(String? id) {
      if (id == null || id == autoMirrorId) return;
      for (final m in availableMirrors) {
        if (m.id == id && !ordered.any((e) => e.id == m.id)) {
          ordered.add(m);
          return;
        }
      }
    }

    final preferred = preferredMirrorId;
    if (preferred != autoMirrorId) {
      addById(preferred);
    } else {
      addById(lastWorkingMirrorId);
    }

    for (final mirror in availableMirrors) {
      if (!ordered.any((e) => e.id == mirror.id)) {
        ordered.add(mirror);
      }
    }
    return ordered;
  }

  /// 解析当前镜像的本地化显示名称
  String mirrorDisplayName(String mirrorId, AppLocalizations l10n) {
    if (mirrorId == autoMirrorId) return l10n.updateMirrorAuto;
    if (mirrorId == directMirrorId) return l10n.updateMirrorDirect;
    for (final m in availableMirrors) {
      if (m.id == mirrorId) return m.name;
    }
    return mirrorId;
  }

  /// 是否处于冷却 CD 中
  bool get isThrottleActive =>
      _lastCheckTime != null &&
      DateTime.now().difference(_lastCheckTime!) < const Duration(seconds: 3);

  /// 检查更新并在发现新版本时显示弹窗
  Future<void> checkAndShowUpdateDialog(
    BuildContext context, {
    bool showNoUpdateToast = true,
  }) async {
    if (isThrottleActive) {
      _logV('Update check throttled');
      return;
    }
    _lastCheckTime = DateTime.now();

    final updateInfo = await checkUpdate();
    if (context.mounted) {
      if (updateInfo != null && updateInfo.hasUpdate) {
        await showDialog<void>(
          context: context,
          builder: (context) => UpdateDialog(updateInfo: updateInfo),
        );
      } else if (showNoUpdateToast) {
        final l10n = AppLocalizations.of(context)!;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(l10n.alreadyLatest),
            behavior: SnackBarBehavior.floating,
            width: 200,
          ),
        );
      }
    }
  }

  /// 检查更新（双链路 + 多源自动回退：先尝试 Release API，全部失败再回退 Releases Atom + 资产页）
  Future<UpdateInfo?> checkUpdate() async {
    try {
      final currentVersion = await _loadCurrentVersion();
      final supportedAbis = await _loadSupportedAbis();
      final candidates = buildCandidateMirrors();

      _logV('Check update: current=$currentVersion, candidates=${candidates.length}');

      // 链路 1：多源探测 GitHub Release API（优先直连与支持 API 反代的镜像）
      final apiCandidates = [
        ...candidates.where((m) => m.isDirect),
        ...candidates.where((m) => !m.isDirect),
      ];
      // 若用户明确锁定非 auto 镜像，或上次已有成功的镜像，保持用户顺序优先
      final orderedApiCandidates = preferredMirrorId != autoMirrorId ||
              lastWorkingMirrorId != null
          ? candidates
          : apiCandidates;

      for (final mirror in orderedApiCandidates) {
        final result = await _tryFetchViaApi(
          mirror: mirror,
          currentVersion: currentVersion,
          supportedAbis: supportedAbis,
        );
        if (result != null) {
          await _recordWorkingMirror(mirror.id);
          return result;
        }
      }

      // 链路 2：API 被阻断或限流时，自动回退至 Releases Atom/expanded_assets 解析（绝大多数代理放行）
      for (final mirror in candidates) {
        final result = await _tryFetchViaReleasesFeed(
          mirror: mirror,
          currentVersion: currentVersion,
          supportedAbis: supportedAbis,
        );
        if (result != null) {
          await _recordWorkingMirror(mirror.id);
          return result;
        }
      }

      return null;
    } catch (e) {
      _logW('Failed to check update', error: e);
      return null;
    }
  }

  Future<UpdateInfo?> _tryFetchViaApi({
    required UpdateMirror mirror,
    required String currentVersion,
    required List<String> supportedAbis,
  }) async {
    final targetUrl = mirror.resolveUrl(releasesApiUrl);
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        targetUrl,
        options: Options(
          sendTimeout: const Duration(seconds: 8),
          receiveTimeout: const Duration(seconds: 8),
          headers: const {'Accept': 'application/vnd.github+json'},
        ),
      );
      if (response.statusCode != 200 || response.data == null) {
        return null;
      }

      final data = response.data!;
      final tagName = data['tag_name'] as String?;
      if (tagName == null || tagName.isEmpty) return null;

      final latestVersion =
          tagName.startsWith('v') ? tagName.substring(1) : tagName;
      final body = data['body'] as String?;
      final assets = (data['assets'] as List<dynamic>? ?? [])
          .whereType<Map<String, dynamic>>()
          .toList();

      final bestAsset = selectBestApkAsset(assets, supportedAbis);
      final downloadUrl = bestAsset?['browser_download_url'] as String?;
      final hasCompatibleAsset = downloadUrl != null && downloadUrl.isNotEmpty;
      final hasUpdate =
          hasCompatibleAsset && _compareVersions(currentVersion, latestVersion);

      _logI(
        'API check succeeded via ${mirror.id}: latest=$latestVersion, hasUpdate=$hasUpdate',
      );

      return UpdateInfo(
        hasUpdate: hasUpdate,
        latestVersion: latestVersion,
        currentVersion: currentVersion,
        downloadUrl: downloadUrl,
        releaseNotes: body,
        tagName: tagName,
        resolvedMirrorId: mirror.id,
        resolvedMirrorName: mirror.name,
      );
    } catch (e) {
      _logW('API check via ${mirror.id} failed', error: e);
      return null;
    }
  }

  Future<UpdateInfo?> _tryFetchViaReleasesFeed({
    required UpdateMirror mirror,
    required String currentVersion,
    required List<String> supportedAbis,
  }) async {
    try {
      final atomUrl = mirror.resolveUrl(releasesAtomUrl);
      final atomResp = await _dio.get<String>(
        atomUrl,
        options: Options(
          responseType: ResponseType.plain,
          sendTimeout: const Duration(seconds: 8),
          receiveTimeout: const Duration(seconds: 8),
        ),
      );
      if (atomResp.statusCode != 200 || atomResp.data == null) return null;

      final tagMatch = RegExp(
        '/releases/tag/([^"<\\s]+)',
      ).firstMatch(atomResp.data!);
      if (tagMatch == null) return null;
      final tagName = Uri.decodeComponent(tagMatch.group(1)!);
      final latestVersion =
          tagName.startsWith('v') ? tagName.substring(1) : tagName;

      // 拉取 expanded_assets HTML 片段获取各分 ABI 的 APK 链接
      final expandedAssetsRaw =
          'https://github.com/$repoOwner/$repoName/releases/expanded_assets/$tagName';
      final assetsResp = await _dio.get<String>(
        mirror.resolveUrl(expandedAssetsRaw),
        options: Options(
          responseType: ResponseType.plain,
          sendTimeout: const Duration(seconds: 8),
          receiveTimeout: const Duration(seconds: 8),
        ),
      );

      final fakeAssets = <Map<String, dynamic>>[];
      if (assetsResp.statusCode == 200 && assetsResp.data != null) {
        final hrefRegex = RegExp(
          'href="([^"]*/releases/download/[^"]+\\.apk)"',
          caseSensitive: false,
        );
        for (final match in hrefRegex.allMatches(assetsResp.data!)) {
          final href = match.group(1)!;
          final rawGitHubUrl = href.startsWith('http')
              ? UpdateMirror.stripMirrorPrefix(href)
              : 'https://github.com${href.startsWith('/') ? '' : '/'}$href';
          final fileName = rawGitHubUrl.split('/').last;
          fakeAssets.add({
            'name': fileName,
            'browser_download_url': rawGitHubUrl,
          });
        }
      }

      final bestAsset = selectBestApkAsset(fakeAssets, supportedAbis);
      final downloadUrl = bestAsset?['browser_download_url'] as String?;
      final hasCompatibleAsset = downloadUrl != null && downloadUrl.isNotEmpty;
      final hasUpdate =
          hasCompatibleAsset && _compareVersions(currentVersion, latestVersion);

      if (!hasCompatibleAsset) return null;

      _logI(
        'Feed fallback check succeeded via ${mirror.id}: latest=$latestVersion, hasUpdate=$hasUpdate',
      );

      return UpdateInfo(
        hasUpdate: hasUpdate,
        latestVersion: latestVersion,
        currentVersion: currentVersion,
        downloadUrl: downloadUrl,
        tagName: tagName,
        resolvedMirrorId: mirror.id,
        resolvedMirrorName: mirror.name,
      );
    } catch (e) {
      _logW('Feed fallback check via ${mirror.id} failed', error: e);
      return null;
    }
  }

  /// 根据设备 supportedAbis 从 Release assets 中选择最合适的 APK
  static Map<String, dynamic>? selectBestApkAsset(
    List<Map<String, dynamic>> assets,
    List<String> supportedAbis,
  ) {
    final apks = assets.where((asset) {
      final name = (asset['name'] as String? ?? '').toLowerCase();
      return name.endsWith('.apk');
    }).toList();
    if (apks.isEmpty) return null;

    for (final rawAbi in supportedAbis) {
      final abi = rawAbi.toLowerCase();
      final matched = apks.where((asset) {
        final name = (asset['name'] as String? ?? '').toLowerCase();
        if (name.contains(abi)) return true;
        if (abi == 'arm64-v8a' && name.contains('arm64')) return true;
        if (abi == 'armeabi-v7a' &&
            (name.contains('armeabi-v7a') || name.contains('arm32'))) {
          return true;
        }
        return false;
      }).toList();
      if (matched.isNotEmpty) return matched.first;
    }

    // 优先通用包（包含 universal 或未标明特定 ABI）
    const knownAbiTokens = ['arm64', 'v8a', 'armeabi', 'v7a', 'x86_64', 'x86'];
    for (final asset in apks) {
      final name = (asset['name'] as String? ?? '').toLowerCase();
      if (name.contains('universal') ||
          !knownAbiTokens.any(name.contains)) {
        return asset;
      }
    }

    return apks.first;
  }

  /// 比较版本号 (支持带有 `+build` 或 `-pre` 后缀的版本字符串)
  /// 返回 true 如果 latest > current
  bool _compareVersions(String current, String latest) {
    try {
      String cleanCore(String raw) => raw.split('+').first.split('-').first;
      final cParts = cleanCore(current).split('.').map(int.parse).toList();
      final lParts = cleanCore(latest).split('.').map(int.parse).toList();

      final len = cParts.length > lParts.length ? cParts.length : lParts.length;

      for (var i = 0; i < len; i++) {
        final c = i < cParts.length ? cParts[i] : 0;
        final l = i < lParts.length ? lParts[i] : 0;

        if (l > c) return true;
        if (l < c) return false;
      }
      return false;
    } catch (e) {
      _logW('Version parse error: current=$current, latest=$latest', error: e);
      return latest != current;
    }
  }

  /// 获取经过指定或首选节点映射的下载地址
  String getProxiedUrl(String url, {int? mirrorIndex}) {
    if (!url.contains('github.com')) return url;
    if (mirrorIndex != null) {
      final list = availableMirrors.where((m) => !m.isDirect).toList();
      final mirror = list[mirrorIndex % list.length];
      return mirror.resolveUrl(url);
    }
    final candidates = buildCandidateMirrors();
    return candidates.first.resolveUrl(url);
  }

  /// 下载更新安装包（支持应用内自动多镜像回退、官方直连兜底与 CancelToken 中断）
  Future<void> downloadUpdate({
    required String url,
    required String fileName,
    required AppLocalizations l10n,
    required void Function(double progress) onProgress,
    required void Function(String filePath) onCompleted,
    required void Function(String error) onError,
    void Function(UpdateMirror mirror, int attempt, int total)? onMirrorAttempt,
    VoidCallback? onCancelled,
    CancelToken? cancelToken,
  }) async {
    if (url.trim().isEmpty) {
      onError(l10n.allMirrorsFailed);
      return;
    }

    final candidates = buildCandidateMirrors();
    await _cleanUpdatesDirectory();

    final updatesDir = await _ensureUpdatesDirectory();
    final targetPath = p.join(updatesDir.path, fileName);
    final partPath = '$targetPath.part';

    for (var i = 0; i < candidates.length; i++) {
      if (cancelToken?.isCancelled ?? false) {
        onCancelled?.call();
        return;
      }

      final mirror = candidates[i];
      onMirrorAttempt?.call(mirror, i + 1, candidates.length);
      final proxiedUrl = mirror.resolveUrl(url);
      _logI(
        'Attempting download (${i + 1}/${candidates.length} ${mirror.id}): $proxiedUrl',
      );

      try {
        final partFile = File(partPath);
        if (partFile.existsSync()) {
          await partFile.delete();
        }

        await _dio.download(
          proxiedUrl,
          partPath,
          cancelToken: cancelToken,
          onReceiveProgress: (received, total) {
            if (total > 0) {
              onProgress((received / total).clamp(0.0, 1.0));
            }
          },
        );

        final downloadedFile = File(partPath);
        if (!downloadedFile.existsSync() || downloadedFile.lengthSync() <= 0) {
          throw Exception('Downloaded file is empty');
        }

        final finalFile = File(targetPath);
        if (finalFile.existsSync()) {
          await finalFile.delete();
        }
        await downloadedFile.rename(targetPath);

        await _recordWorkingMirror(mirror.id);
        onCompleted(targetPath);
        return;
      } on DioException catch (e) {
        if (e.type == DioExceptionType.cancel ||
            (cancelToken?.isCancelled ?? false)) {
          _logI('Download cancelled by user');
          await _safeDeleteFile(partPath);
          onCancelled?.call();
          return;
        }
        _logW('Mirror ${mirror.id} download failed, falling back...', error: e);
      } catch (e) {
        _logW('Mirror ${mirror.id} download failed, falling back...', error: e);
      }
    }

    await _safeDeleteFile(partPath);
    onError(l10n.allMirrorsFailed);
  }

  /// 清理由此服务下载的所有更新文件 (临时目录)
  Future<void> clearDownloadedUpdates() async {
    await _cleanUpdatesDirectory();
  }

  /// 弹出应用内更新镜像源选择面板并持久化选择结果
  Future<bool> showMirrorPicker(BuildContext context) async {
    final l10n = AppLocalizations.of(context)!;
    final currentId = preferredMirrorId;
    var changed = false;

    await showCupertinoModalPopup<void>(
      context: context,
      builder: (ctx) => CupertinoActionSheet(
        title: Text(l10n.updateSelectMirrorTitle),
        actions: [
          CupertinoActionSheetAction(
            isDefaultAction: currentId == autoMirrorId,
            onPressed: () async {
              await setPreferredMirror(autoMirrorId);
              changed = true;
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: Text(l10n.updateMirrorAuto),
          ),
          ...availableMirrors.map(
            (mirror) => CupertinoActionSheetAction(
              isDefaultAction: currentId == mirror.id,
              onPressed: () async {
                await setPreferredMirror(mirror.id);
                changed = true;
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: Text(mirrorDisplayName(mirror.id, l10n)),
            ),
          ),
        ],
        cancelButton: CupertinoActionSheetAction(
          onPressed: () => Navigator.pop(ctx),
          child: Text(l10n.cancel),
        ),
      ),
    );
    return changed;
  }

  Future<Directory> _getUpdatesDirectory() async {
    final tempDir = _tempDirLoader != null
        ? await _tempDirLoader()
        : await getTemporaryDirectory();
    return Directory(p.join(tempDir.path, 'updates'));
  }

  Future<Directory> _ensureUpdatesDirectory() async {
    final updatesDir = await _getUpdatesDirectory();
    if (!updatesDir.existsSync()) {
      updatesDir.createSync(recursive: true);
    }
    return updatesDir;
  }

  Future<void> _cleanUpdatesDirectory() async {
    try {
      final updatesDir = await _getUpdatesDirectory();
      if (updatesDir.existsSync()) {
        await updatesDir.delete(recursive: true);
      }
    } catch (e) {
      _logW('Failed to clear updates folder', error: e);
    }
  }

  Future<void> _safeDeleteFile(String path) async {
    try {
      final f = File(path);
      if (f.existsSync()) await f.delete();
    } catch (_) {}
  }

  Future<String> _loadCurrentVersion() async {
    if (_currentVersionLoader != null) return _currentVersionLoader();
    final info = await PackageInfo.fromPlatform();
    return info.version;
  }

  Future<List<String>> _loadSupportedAbis() async {
    if (_supportedAbisLoader != null) return _supportedAbisLoader();
    try {
      if (!Platform.isAndroid) return const [];
      final androidInfo = await DeviceInfoPlugin().androidInfo;
      return androidInfo.supportedAbis;
    } catch (_) {
      return const [];
    }
  }

  void _logV(String msg) {
    if (locator.isRegistered<LogService>()) {
      locator<LogService>().v(msg, tag: 'UpdateService');
    }
  }

  void _logI(String msg) {
    if (locator.isRegistered<LogService>()) {
      locator<LogService>().i(msg, tag: 'UpdateService');
    }
  }

  void _logW(String msg, {Object? error}) {
    if (locator.isRegistered<LogService>()) {
      locator<LogService>().w(msg, error: error, tag: 'UpdateService');
    }
  }
}
