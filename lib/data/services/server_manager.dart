import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';
import 'package:xremby/core/di/service_locator.dart';
import 'package:xremby/core/services/secure_storage_service.dart';
import 'package:xremby/data/models/emby_item.dart';
import 'package:xremby/data/models/server_profile.dart';
import 'package:xremby/data/services/auth/auth_service.dart';
import 'package:xremby/features/settings/logic/settings_cubit.dart';
import 'package:xremby/shared/utils/logger.dart';

/// 多服务器管理服务
///
/// 管理多个 Emby 服务器配置的完整生命周期：
/// 添加、编辑、删除、切换。切换时自动更新 [AuthService] 凭据并清空缓存。
class ServerManager extends ChangeNotifier {
  ServerManager();

  final _storage = SecureStorageService.instance;
  static const _uuid = Uuid();

  List<ServerProfile> _servers = [];
  ServerProfile? _activeServer;

  /// 所有已保存的服务器列表
  List<ServerProfile> get servers => List.unmodifiable(_servers);

  /// 当前激活的服务器
  ServerProfile? get activeServer => _activeServer;

  /// 是否有至少一个服务器
  bool get hasServers => _servers.isNotEmpty;

  // ───── 初始化 ─────

  /// 启动时从安全存储加载所有已保存的服务器
  Future<void> init() async {
    debugPrint('🔧 [ServerManager] 开始初始化...');

    try {
      // 1. 加载所有已保存的服务器
      final profilesJson = await _storage.getAllServerProfiles();
      _servers = profilesJson
          .map((json) {
            try {
              return ServerProfile.fromJson(json);
            } catch (e) {
              debugPrint('⚠️ [ServerManager] 解析服务器配置失败: $e');
              return null;
            }
          })
          .whereType<ServerProfile>()
          .toList();

      // 按最后使用时间排序
      _servers.sort((a, b) => b.lastUsed.compareTo(a.lastUsed));

      debugPrint('✅ [ServerManager] 加载了 ${_servers.length} 个服务器');

      // 2. 恢复上次激活的服务器
      if (_servers.isNotEmpty) {
        final activeId = await _storage.getActiveServerId();
        if (activeId != null) {
          final match = _servers.where((s) => s.id == activeId);
          if (match.isNotEmpty) {
            _activeServer = match.first;
          }
        }
        // 如果没有指定的激活服务器，使用最近使用的
        _activeServer ??= _servers.first;

        // 3. 将激活服务器的凭据写入 AuthService
        _applyToAuth(_activeServer!);
        debugPrint(
          '✅ [ServerManager] 激活服务器: ${_activeServer!.name} (${LogService.redactUrl(_activeServer!.baseUrl, maskHost: true)})',
        );
      } else {
        debugPrint('ℹ️ [ServerManager] 无已保存的服务器');
      }
    } catch (e) {
      debugPrint('❌ [ServerManager] 初始化失败: $e');
    }
  }

  // ───── CRUD 操作 ─────

  /// 添加一个新服务器（登录成功后调用）
  Future<void> addServer(ServerProfile profile) async {
    debugPrint('➕ [ServerManager] 添加服务器: ${profile.name}');

    // 检查是否已存在相同 baseUrl + userId 的服务器
    final existingIndex = _servers.indexWhere(
      (s) => s.baseUrl == profile.baseUrl && s.userId == profile.userId,
    );

    if (existingIndex >= 0) {
      // 如果已存在，更新而非新增
      _servers[existingIndex] = profile;
      debugPrint('ℹ️ [ServerManager] 已存在相同服务器，执行更新');
    } else {
      _servers.add(profile);
    }

    // 持久化
    await _saveProfile(profile);

    // 自动切换到新添加的服务器
    await switchServer(profile.id);
  }

  /// 更新服务器配置（编辑名称等）
  Future<void> updateServer(ServerProfile updatedProfile) async {
    final index = _servers.indexWhere((s) => s.id == updatedProfile.id);
    if (index < 0) return;

    _servers[index] = updatedProfile;
    await _saveProfile(updatedProfile);

    // 如果更新的是当前激活的服务器，同步更新 AuthService
    if (_activeServer?.id == updatedProfile.id) {
      _activeServer = updatedProfile;
      _applyToAuth(updatedProfile);
    }

    notifyListeners();
  }

  /// 删除一个服务器
  Future<void> removeServer(String id) async {
    debugPrint('🗑️ [ServerManager] 删除服务器: $id');

    _servers.removeWhere((s) => s.id == id);
    await _storage.deleteServerProfile(id);

    // 如果删除的是当前激活的服务器
    if (_activeServer?.id == id) {
      if (_servers.isNotEmpty) {
        // 切换到列表中的第一个
        await switchServer(_servers.first.id);
      } else {
        // 没有服务器了
        _activeServer = null;
        locator<AuthService>().isLoggedIn.value = false;
        notifyListeners();
      }
    } else {
      notifyListeners();
    }
  }

  /// 切换激活的服务器
  Future<void> switchServer(String id) async {
    if (_activeServer?.id == id) return;

    final target = _servers.where((s) => s.id == id);
    if (target.isEmpty) {
      debugPrint('❌ [ServerManager] 未找到 ID 为 $id 的服务器');
      return;
    }

    final profile = target.first;
    debugPrint(
      '🔄 [ServerManager] 切换到: ${profile.name} (${LogService.redactUrl(profile.baseUrl, maskHost: true)})',
    );

    // 更新最后使用时间
    final updated = profile.copyWith(lastUsed: DateTime.now());
    final index = _servers.indexWhere((s) => s.id == id);
    if (index >= 0) _servers[index] = updated;
    await _saveProfile(updated);

    _activeServer = updated;
    await _storage.saveActiveServerId(id);

    // 核心：更新 AuthService 凭据
    _applyToAuth(updated);

    // 清空所有缓存并重新加载服务器相关设置
    try {
      locator.embyRepository.clearCache();
      await locator<SettingsCubit>().loadSettings();
    } catch (_) {}

    notifyListeners();
  }

  /// [新增] 刷新所有已保存服务器的媒体统计数据 (电影/剧集数量)
  ///
  /// [force] 是否强制刷新。如果为 false，则应用 30 分钟冷却逻辑减少后台压力。
  Future<void> refreshAllServerStats({bool force = false}) async {
    debugPrint('📊 [ServerManager] 开始刷新服务器统计数据 (force: $force)');

    final repo = locator.embyRepository;
    bool hasChanges = false;
    final now = DateTime.now();

    for (int i = 0; i < _servers.length; i++) {
      final server = _servers[i];

      // 1. 冷却逻辑：如果不到 30 分钟且非强制，跳过此服务器
      if (!force &&
          server.statsLastUpdated != null &&
          now.difference(server.statsLastUpdated!).inMinutes < 30) {
        debugPrint('⏭️ [ServerManager] ${server.name} 处于刷新冷却期，跳过');
        continue;
      }

      try {
        // 2. 远程获取统计
        final counts = await repo.getRemoteServerCounts(server);

        // 3. 更新内存和持久化
        _servers[i] = server.copyWith(
          movieCount: counts['movieCount'],
          seriesCount: counts['seriesCount'],
          statsLastUpdated: now,
        );

        if (_activeServer?.id == server.id) {
          _activeServer = _servers[i];
        }

        await _saveProfile(_servers[i]);
        hasChanges = true;
        debugPrint('✅ [ServerManager] ${server.name} 统计更新成功: ${counts['movieCount']} 影 / ${counts['seriesCount']} 剧');
      } catch (e) {
        debugPrint('⚠️ [ServerManager] 无法刷新服务器 ${server.name} 的统计: $e');
      }
    }

    if (hasChanges) {
      notifyListeners();
    }
  }


  /// [跨站聚合] 在所有其他活跃服务器中查找与指定项目匹配的项目
  /// 用于详情页显示来自不同服务器的媒体版本
  Future<List<Map<String, dynamic>>> findItemOnOtherServers(
    EmbyItem sourceItem,
  ) async {
    final providerIds = sourceItem.providerIds;
    // 基础校验：如果没有外部 ID (如 TMDb/IMDb)，则无法进行精准跨站匹配
    if (providerIds == null || providerIds.isEmpty) return [];

    final results = <Map<String, dynamic>>[];
    final auth = locator<AuthService>();
    final oldProfile = _activeServer;

    // 1. 甄别其他可用服务器
    final otherServers = _servers.where((s) => s.id != oldProfile?.id).toList();

    // 2. 依次轮询（此处必须串行以维持全局 AuthService 上下文的独立性）
    for (final server in otherServers) {
      try {
        // 环境凭据占位
        auth.applyServerProfile(server);

        final repo = locator.embyRepository;
        final matches = await repo.findItemsByProviderId(
          providerIds: providerIds,
          itemType: sourceItem.type,
        );

        if (matches.isNotEmpty) {
          // 精确匹配决策：如果是 Episode，需要额外校验 [季号] 和 [集号]
          EmbyItem? bestMatch;
          if (sourceItem.isEpisode) {
            try {
              bestMatch = matches.firstWhere(
                (m) =>
                    m.parentIndexNumber == sourceItem.parentIndexNumber &&
                    m.indexNumber == sourceItem.indexNumber,
              );
            } catch (_) {}
          } else {
            bestMatch = matches.first;
          }

          if (bestMatch != null) {
            // [关键] 将目标服务器 ID 注入 Item，以便 UI 层识别并触发切换
            final itemWithServer = bestMatch.copyWith(serverId: server.id);
            results.add({'server': server, 'item': itemWithServer});
          }
        }
      } catch (e) {
        debugPrint('⚠️ [ServerManager] 在服务器 ${server.name} 尝试匹配时异常: $e');
      } finally {
        // 环境凭据回滚：确保主线程活跃服务器不会漂移
        if (oldProfile != null) {
          auth.applyServerProfile(oldProfile);
        }
      }
    }

    return results;
  }

  // ───── 工具方法 ─────

  /// 生成一个新的服务器 UUID
  static String generateId() => _uuid.v4();

  /// 将 ServerProfile 的凭据写入 AuthService
  void _applyToAuth(ServerProfile profile) {
    final auth = locator<AuthService>();
    auth.applyServerProfile(profile);
  }

  /// 持久化服务器配置到安全存储
  Future<void> _saveProfile(ServerProfile profile) async {
    await _storage.saveServerProfile(profile.id, jsonEncode(profile.toJson()));
  }
}
