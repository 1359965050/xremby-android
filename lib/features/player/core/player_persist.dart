import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:xremby/data/sources/local/app_database.dart';
import 'package:xremby/shared/utils/logger.dart';


// 播放记录 - 数据模型保持一致
class PlaybackRecord {
  PlaybackRecord({
    required this.itemId,
    this.name,
    this.type,
    this.primaryImageTag,
    this.backdropImageTag,
    this.seriesName,
    this.seriesId,
    this.seasonNumber,
    this.episodeNumber,
    required this.position,
    required this.lastPlayed,
    this.isFinished = false,
    this.isSynced = true,
  });

  // 从 Drift 数据对象创建
  factory PlaybackRecord.fromData(PlaybackHistoryData data) => PlaybackRecord(
        itemId: data.itemId,
        name: data.name,
        type: data.type,
        primaryImageTag: data.primaryImageTag,
        backdropImageTag: data.backdropImageTag,
        seriesName: data.seriesName,
        seriesId: data.seriesId,
        seasonNumber: data.seasonNumber,
        episodeNumber: data.episodeNumber,
        position: Duration(milliseconds: data.positionMs),
        lastPlayed: data.lastPlayed,
        isFinished: data.isFinished,
        isSynced: data.isSynced,
      );

  final String itemId;
  final Duration position;
  final DateTime lastPlayed;
  final bool isFinished;
  final bool isSynced;
  final String? name;
  final String? type;
  final String? primaryImageTag;
  final String? backdropImageTag;
  final String? seriesName;
  final int? seasonNumber;
  final int? episodeNumber;
  final String? seriesId;
}

// 播放器持久化服务
class PlayerPersist {
  PlayerPersist({
    required this.database,
    required this.logger,
  });

  final AppDatabase database;
  final LogService logger;

  // 设置键名 (与数据库表字段映射)
  static const String _lastPlayedItemKey = 'last_played_item';
  static const String _volumeKey = 'player_volume';
  static const String _playbackSpeedKey = 'playback_speed';
  static const String _videoAspectModeKey = 'video_aspect_mode';

  Future<void> init() async {
    logger.d('PlayerPersist (SQLite) 已就绪');
  }

  Future<void> savePlaybackPosition(
    String itemId,
    Duration position, {
    bool isSynced = false,
    String? name,
    String? type,
    String? primaryImageTag,
    String? backdropImageTag,
    String? seriesName,
    String? seriesId,
    int? seasonNumber,
    int? episodeNumber,
  }) async {
    try {
      final now = DateTime.now();
      await database.savePlaybackHistory(
        PlaybackHistoriesCompanion.insert(
          itemId: itemId,
          name: Value(name),
          type: Value(type),
          primaryImageTag: Value(primaryImageTag),
          backdropImageTag: Value(backdropImageTag),
          seriesName: Value(seriesName),
          seriesId: Value(seriesId),
          seasonNumber: Value(seasonNumber),
          episodeNumber: Value(episodeNumber),
          positionMs: Value(position.inMilliseconds),
          lastPlayed: now,
          isSynced: Value(isSynced),
        ),
      );
      logger.d('保存播放位置成功 (SQLite): $itemId ($name), $position');
    } catch (e, stack) {
      logger.e('保存播放位置失败', error: e, stackTrace: stack, tag: 'PlayerPersist');
    }
  }

  Future<Duration?> getPlaybackPosition(String itemId) async {
    try {
      final history = await database.getPlaybackHistory(itemId);
      return history != null ? Duration(milliseconds: history.positionMs) : null;
    } catch (e, stack) {
      logger.e('获取播放位置失败', error: e, stackTrace: stack, tag: 'PlayerPersist');
      return null;
    }
  }

  Future<void> removePlaybackPosition(String itemId) async {
    try {
      await database.deletePlaybackHistory(itemId);
      logger.d('删除播放位置记录成功: $itemId');
    } catch (e, stack) {
      logger.e('删除播放位置记录失败', error: e, stackTrace: stack, tag: 'PlayerPersist');
    }
  }

  Future<void> markAsFinished(String itemId, {bool isSynced = false}) async {
    try {
      final now = DateTime.now();
      await database.savePlaybackHistory(
        PlaybackHistoriesCompanion.insert(
          itemId: itemId,
          lastPlayed: now,
          positionMs: const Value(0),
          isFinished: const Value(true),
          isSynced: Value(isSynced),
        ),
      );
      logger.d('标记播放完成成功: $itemId');
    } catch (e, stack) {
      logger.e('标记播放完成失败', error: e, stackTrace: stack, tag: 'PlayerPersist');
    }
  }

  Future<List<PlaybackRecord>> getUnsyncedHistory() async {
    try {
      final list = await database.getUnsyncedHistory();
      return list.map(PlaybackRecord.fromData).toList();
    } catch (e) {
      logger.e('获取未同步历史失败: $e', tag: 'PlayerPersist');
      return [];
    }
  }

  Future<void> markAsSynced(String itemId) async {
    try {
      final existing = await database.getPlaybackHistory(itemId);
      if (existing != null) {
        await database.savePlaybackHistory(
          PlaybackHistoriesCompanion.insert(
            itemId: itemId,
            lastPlayed: existing.lastPlayed,
            isSynced: const Value(true),
          ),
        );
        logger.d('标记同步完成: $itemId');
      }
    } catch (e) {
      logger.e('标记同步完成失败: $e', tag: 'PlayerPersist');
    }
  }

  Future<void> saveLastPlayedItem(String itemId) async {
    try {
      await database.savePlayerSetting(_lastPlayedItemKey, itemId);
    } catch (e, stack) {
      logger.e('保存最后播放项目失败', error: e, stackTrace: stack, tag: 'PlayerPersist');
    }
  }

  Future<String?> getLastPlayedItem() async {
    try {
      return await database.getPlayerSetting(_lastPlayedItemKey);
    } catch (e, stack) {
      logger.e('获取最后播放项目失败', error: e, stackTrace: stack, tag: 'PlayerPersist');
      return null;
    }
  }

  Future<void> saveVolume(double volume) async {
    try {
      await database.savePlayerSetting(_volumeKey, volume.toString());
    } catch (e, stack) {
      logger.e('保存音量失败', error: e, stackTrace: stack, tag: 'PlayerPersist');
    }
  }

  Future<double> getVolume() async {
    try {
      final val = await database.getPlayerSetting(_volumeKey);
      return val != null ? double.parse(val) : 1.0;
    } catch (e, stack) {
      logger.e('获取音量失败', error: e, stackTrace: stack, tag: 'PlayerPersist');
      return 1.0;
    }
  }

  Future<void> savePlaybackSpeed(double speed) async {
    try {
      await database.savePlayerSetting(_playbackSpeedKey, speed.toString());
    } catch (e, stack) {
      logger.e('保存播放速度失败', error: e, stackTrace: stack, tag: 'PlayerPersist');
    }
  }

  Future<double> getPlaybackSpeed() async {
    try {
      final val = await database.getPlayerSetting(_playbackSpeedKey);
      return val != null ? double.parse(val) : 1.0;
    } catch (e, stack) {
      logger.e('获取播放速度失败', error: e, stackTrace: stack, tag: 'PlayerPersist');
      return 1.0;
    }
  }

  Future<void> clearAllRecord() async {
    try {
      await database.clearAllPlaybackHistory();
      await database.deletePlayerSetting(_lastPlayedItemKey);
      logger.d('清除所有播放记录成功');
    } catch (e, stack) {
      logger.e('清除所有播放记录失败', error: e, stackTrace: stack, tag: 'PlayerPersist');
    }
  }

  Future<List<PlaybackRecord>> getAllRecords() async {
    try {
      final list = await database.getAllPlaybackHistory();
      return list.map(PlaybackRecord.fromData).toList();
    } catch (e, stack) {
      logger.e('获取所有播放历史失败', error: e, stackTrace: stack, tag: 'PlayerPersist');
      return [];
    }
  }

  // --- 音轨/字幕偏好记忆 ---

  String _getTrackPrefKey(String seriesId, String type) =>
      'pref_${type}_$seriesId';

  Future<void> saveTrackPreference(
    String seriesId,
    String type,
    String? language,
    String? title,
  ) async {
    try {
      final key = _getTrackPrefKey(seriesId, type);
      final value = '$language|$title|${DateTime.now().millisecondsSinceEpoch}';
      await database.savePlayerSetting(key, value);
      logger.d('💾 保存轨道偏好 ($seriesId): $type -> $language / $title');
    } catch (e, stack) {
      logger.e('保存轨道偏好失败', error: e, stackTrace: stack, tag: 'PlayerPersist');
    }
  }

  Future<Map<String, dynamic>?> getTrackPreference(
    String seriesId,
    String type,
  ) async {
    try {
      final key = _getTrackPrefKey(seriesId, type);
      final data = await database.getPlayerSetting(key);
      if (data != null) {
        final parts = data.split('|');
        if (parts.length >= 2) {
          return {
            'language': parts[0],
            'title': parts[1],
          };
        }
      }
      return null;
    } catch (e, stack) {
      logger.e('获取轨道偏好失败', error: e, stackTrace: stack, tag: 'PlayerPersist');
      return null;
    }
  }

  // --- 跨集弹幕源偏好记忆 ---

  String _getDanmuPrefKey(String seriesKey) => 'pref_danmu_$seriesKey';

  Future<void> saveDanmuPreference(
    String seriesKey, {
    required int animeId,
    required String animeTitle,
    int? episodeOffset,
  }) async {
    try {
      final payload = jsonEncode({
        'animeId': animeId,
        'animeTitle': animeTitle,
        'episodeOffset': episodeOffset ?? 0,
        'updatedAt': DateTime.now().millisecondsSinceEpoch,
      });
      await database.savePlayerSetting(_getDanmuPrefKey(seriesKey), payload);
      logger.d(
        '💾 保存弹幕源偏好 ($seriesKey): $animeTitle (#$animeId, offset=${episodeOffset ?? 0})',
      );
    } catch (e, stack) {
      logger.e('保存弹幕源偏好失败', error: e, stackTrace: stack, tag: 'PlayerPersist');
    }
  }

  Future<({int animeId, String animeTitle, int episodeOffset})?>
      getDanmuPreference(String seriesKey) async {
    try {
      final raw = await database.getPlayerSetting(_getDanmuPrefKey(seriesKey));
      if (raw == null || raw.isEmpty) return null;
      final map = jsonDecode(raw) as Map<String, dynamic>;
      final animeId = (map['animeId'] as num?)?.toInt();
      if (animeId == null || animeId <= 0) return null;
      return (
        animeId: animeId,
        animeTitle: map['animeTitle'] as String? ?? '',
        episodeOffset: (map['episodeOffset'] as num?)?.toInt() ?? 0,
      );
    } catch (e, stack) {
      logger.e('获取弹幕源偏好失败', error: e, stackTrace: stack, tag: 'PlayerPersist');
      return null;
    }
  }

  // --- 画面比例偏好记忆 ---

  Future<void> saveVideoAspectMode(String modeName) async {
    try {
      await database.savePlayerSetting(_videoAspectModeKey, modeName);
    } catch (e, stack) {
      logger.e('保存画面比例失败', error: e, stackTrace: stack, tag: 'PlayerPersist');
    }
  }

  Future<String?> getVideoAspectMode() async {
    try {
      return await database.getPlayerSetting(_videoAspectModeKey);
    } catch (e, stack) {
      logger.e('获取画面比例失败', error: e, stackTrace: stack, tag: 'PlayerPersist');
      return null;
    }
  }
}
