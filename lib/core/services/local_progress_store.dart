import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:xremby/core/di/service_locator.dart';

/// 待同步的播放进度
class PendingProgress {
  PendingProgress({
    required this.itemId,
    required this.mediaSourceId,
    required this.positionTicks,
    required this.timestamp,
    this.serverId,
    this.playSessionId,
    this.isStopped = false,
  });

  factory PendingProgress.fromJson(Map<String, dynamic> json) =>
      PendingProgress(
        itemId: json['itemId'] as String,
        mediaSourceId: json['mediaSourceId'] as String,
        positionTicks: json['positionTicks'] as int,
        timestamp: DateTime.parse(json['timestamp'] as String),
        serverId: json['serverId'] as String?,
        playSessionId: json['playSessionId'] as String?,
        isStopped: json['isStopped'] as bool? ?? false,
      );

  final String itemId;
  final String mediaSourceId;
  final int positionTicks;
  final DateTime timestamp;
  final String? serverId; // 关联的服务器 ID（多服务器支持）
  final String? playSessionId;
  final bool isStopped; // 是否是停止事件

  Map<String, dynamic> toJson() => {
    'itemId': itemId,
    'mediaSourceId': mediaSourceId,
    'positionTicks': positionTicks,
    'timestamp': timestamp.toIso8601String(),
    'serverId': serverId,
    'playSessionId': playSessionId,
    'isStopped': isStopped,
  };

  /// 生成唯一键（用于去重）
  String get uniqueKey => '${serverId ?? "default"}_$itemId';
}

/// 本地播放进度存储服务
///
/// 用于在网络不可用或上报失败时保存播放进度，
/// 网络恢复后自动同步到服务器。
class LocalProgressStore {
  LocalProgressStore._();
  static final LocalProgressStore instance = LocalProgressStore._();

  static const String _storageKey = 'pending_playback_progress';

  SharedPreferences get _prefs => locator.sharedPreferences;

  /// 保存待同步的进度
  Future<void> savePendingProgress(PendingProgress progress) async {
    final list = await getPendingProgress();

    // 按 uniqueKey 去重，保留最新的
    list.removeWhere((p) => p.uniqueKey == progress.uniqueKey);
    list.add(progress);

    // 限制最大条目数（防止无限增长）
    if (list.length > 100) {
      list.removeRange(0, list.length - 100);
    }

    await _saveList(list);
    debugPrint('💾 [LocalProgressStore] 保存待同步进度: ${progress.itemId}');
  }

  /// 获取所有待同步的进度
  Future<List<PendingProgress>> getPendingProgress() async {
    final jsonStr = _prefs.getString(_storageKey);
    if (jsonStr == null || jsonStr.isEmpty) return [];

    try {
      final decoded = jsonDecode(jsonStr) as List;
      return decoded
          .map((e) => PendingProgress.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (e) {
      debugPrint('⚠️ [LocalProgressStore] 解析失败: $e');
      return [];
    }
  }

  /// 移除已同步的进度
  Future<void> removePendingProgress(String itemId, {String? serverId}) async {
    final list = await getPendingProgress();
    final key = '${serverId ?? "default"}_$itemId';
    list.removeWhere((p) => p.uniqueKey == key);
    await _saveList(list);
    debugPrint('✅ [LocalProgressStore] 移除已同步: $itemId');
  }

  /// 清空所有待同步进度
  Future<void> clearAll() async {
    await _prefs.remove(_storageKey);
    debugPrint('🗑️ [LocalProgressStore] 已清空所有待同步进度');
  }

  /// 获取待同步条目数量
  Future<int> getPendingCount() async {
    final list = await getPendingProgress();
    return list.length;
  }

  Future<void> _saveList(List<PendingProgress> list) async {
    final jsonStr = jsonEncode(list.map((e) => e.toJson()).toList());
    await _prefs.setString(_storageKey, jsonStr);
  }
}
