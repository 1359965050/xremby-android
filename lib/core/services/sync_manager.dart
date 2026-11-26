import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:xremby/core/di/service_locator.dart';
import 'package:xremby/core/services/local_progress_store.dart';
import 'package:xremby/data/repositories/emby_repository.dart';
import 'package:xremby/data/services/auth/auth_service.dart';
import 'package:xremby/features/player/core/player_persist.dart';

/// 播放进度同步管理器
///
/// 负责在网络恢复时自动将本地保存的播放进度同步到服务器。
class SyncManager {
  SyncManager._();
  static final SyncManager instance = SyncManager._();

  StreamSubscription<List<ConnectivityResult>>? _connectivitySubscription;
  bool _isSyncing = false;
  bool _isInitialized = false;

  EmbyRepository get _embyRepo => locator<EmbyRepository>();
  AuthService get _authService => locator<AuthService>();

  /// 初始化同步管理器
  void init() {
    if (_isInitialized) return;
    _isInitialized = true;

    // 监听网络状态变化
    _connectivitySubscription = Connectivity().onConnectivityChanged.listen((
      results,
    ) {
      final hasNetwork = results.any((r) => r != ConnectivityResult.none);
      if (hasNetwork) {
        debugPrint('🌐 [SyncManager] 网络已恢复，检查待同步进度...');
        unawaited(syncPendingProgress());
      }
    });

    // 启动时也检查一次
    unawaited(syncPendingProgress());
  }

  /// 同步所有待上传的播放进度
  Future<void> syncPendingProgress() async {
    if (_isSyncing) {
      debugPrint('⏳ [SyncManager] 同步进行中，跳过');
      return;
    }

    if (!_authService.isLoggedIn.value) {
      debugPrint('⏸️ [SyncManager] 未登录，跳过同步');
      return;
    }

    _isSyncing = true;

    try {
      final pendingList = await LocalProgressStore.instance
          .getPendingProgress();

      if (pendingList.isEmpty) {
        debugPrint('✅ [SyncManager] 无待同步进度');
        return;
      }

      debugPrint('📤 [SyncManager] 开始同步 ${pendingList.length} 条进度...');

      for (final progress in pendingList) {
        try {
          if (progress.isStopped) {
            // 上报停止事件
            await _embyRepo.reportPlaybackStopped(
              itemId: progress.itemId,
              mediaSourceId: progress.mediaSourceId,
              positionTicks: progress.positionTicks,
              playSessionId: progress.playSessionId ?? '',
            );
          } else {
            // 上报进度事件
            await _embyRepo.reportPlaybackProgress(
              itemId: progress.itemId,
              mediaSourceId: progress.mediaSourceId,
              positionTicks: progress.positionTicks,
              playSessionId: progress.playSessionId ?? '',
            );
          }

          // 同步成功，移除本地记录并标记 SQLite 历史已同步
          await LocalProgressStore.instance.removePendingProgress(
            progress.itemId,
            serverId: progress.serverId,
          );
          if (locator.isRegistered<PlayerPersist>()) {
            await locator<PlayerPersist>().markAsSynced(progress.itemId);
          }

          debugPrint('✅ [SyncManager] 同步成功: ${progress.itemId}');
        } catch (e) {
          debugPrint('⚠️ [SyncManager] 同步失败: ${progress.itemId} - $e');
          // 继续处理下一条，不中断
        }
      }

      debugPrint('🎉 [SyncManager] 同步完成');
    } finally {
      _isSyncing = false;
    }
  }

  /// 释放资源
  void dispose() {
    _connectivitySubscription?.cancel();
    _connectivitySubscription = null;
    _isInitialized = false;
  }
}
