import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:xremby/data/dto/emby_item_dto.dart';
import 'package:xremby/data/mappers/emby_item_mapper.dart';
import 'package:xremby/data/mappers/user_data_mapper.dart';
import 'package:xremby/data/models/media_source.dart';

/// Emby 项目领域模型
/// 专注于业务逻辑，不包含序列化逻辑
class EmbyItem extends Equatable {
  const EmbyItem({
    required this.id,
    required this.name,
    required this.type,
    this.serverId,
    this.seriesId,
    this.seriesName,
    this.parentId,
    this.indexNumber,
    this.parentIndexNumber,
    this.imageTags,
    this.backdropImageTags,
    this.userData,
    this.runTimeTicks,
    this.mediaSources,
    this.seriesPrimaryImageTag,
    this.parentPrimaryImageTag,
    this.parentLogoImageTag,
    this.parentBackdropImageTags,
    this.overview,
    this.path,
    this.collectionType,
    this.chapters,
    this.communityRating,
    this.productionYear,
    this.people,
    this.genres,
    this.officialRating,
    this.dateCreated,
    this.childCount,
    this.recursiveItemCount,
    this.providerIds,
  });

  /// 从 JSON 创建 EmbyItem
  ///
  /// 使用 DTO 和 Mapper 层进行数据转换
  /// 保留此方法以保持向后兼容性
  factory EmbyItem.fromJson(Map<String, dynamic> json) {
    try {
      // 使用 DTO 进行 JSON 解析
      final dto = EmbyItemDto.fromJson(json);
      // 使用 Mapper 转换为领域模型
      return EmbyItemMapper.toDomain(dto);
    } catch (e) {
      // 解析失败时返回基本信息
      debugPrint('❌ EmbyItem.fromJson 解析失败: $e');
      return EmbyItem(
        id: json['Id']?.toString() ?? '',
        name: json['Name']?.toString() ?? 'Unknown',
        type: json['Type']?.toString() ?? 'Unknown',
      );
    }
  }

  /// 转换为 JSON (用于本地持久化缓存)
  Map<String, dynamic> toJson() => EmbyItemMapper.toDto(this).toJson();

  final String id;
  final String name;
  final String type; // Movie, Episode, Series, Season...
  final String? serverId;
  final String? seriesId;
  final String? seriesName;
  final String? parentId;
  final int? indexNumber; // 集号
  final int? parentIndexNumber; // 季号
  final Map<String, dynamic>? imageTags;
  final List<dynamic>? backdropImageTags;
  final UserData? userData;
  final int? runTimeTicks;
  final List<MediaSource>? mediaSources;

  // 图片 Tag 字段
  final String? seriesPrimaryImageTag;
  final String? parentPrimaryImageTag;
  final String? parentLogoImageTag;
  final List<dynamic>? parentBackdropImageTags;

  // 辅助字段
  final String? overview;
  final String? path;
  final String? collectionType;
  final List<Chapter>? chapters;

  // 评分和年份字段
  final double? communityRating;
  final int? productionYear;

  // 演职员列表
  final List<Person>? people;

  final List<String>? genres;
  final String? officialRating;

  final DateTime? dateCreated;
  
  // 文件夹项目总数
  final int? childCount;
  
  // 递归项目总数（通常是剧集的总集数）
  final int? recursiveItemCount;

  final Map<String, String>? providerIds;

  // --- 便捷方法 (Getters) ---

  EmbyItem copyWith({
    String? id,
    String? name,
    String? type,
    String? serverId,
    String? seriesId,
    String? seriesName,
    String? parentId,
    int? indexNumber,
    int? parentIndexNumber,
    Map<String, dynamic>? imageTags,
    List<dynamic>? backdropImageTags,
    UserData? userData,
    int? runTimeTicks,
    List<MediaSource>? mediaSources,
    String? seriesPrimaryImageTag,
    String? parentPrimaryImageTag,
    List<dynamic>? parentBackdropImageTags,
    String? overview,
    String? path,
    String? collectionType,
    List<Chapter>? chapters,
    double? communityRating,
    int? productionYear,
    List<Person>? people,
    List<String>? genres,
    String? officialRating,
    DateTime? dateCreated,
    int? childCount,
    int? recursiveItemCount,
    Map<String, String>? providerIds,
  }) => EmbyItem(
    id: id ?? this.id,
    name: name ?? this.name,
    type: type ?? this.type,
    serverId: serverId ?? this.serverId,
    seriesId: seriesId ?? this.seriesId,
    seriesName: seriesName ?? this.seriesName,
    parentId: parentId ?? this.parentId,
    indexNumber: indexNumber ?? this.indexNumber,
    parentIndexNumber: parentIndexNumber ?? this.parentIndexNumber,
    imageTags: imageTags ?? this.imageTags,
    backdropImageTags: backdropImageTags ?? this.backdropImageTags,
    userData: userData ?? this.userData,
    runTimeTicks: runTimeTicks ?? this.runTimeTicks,
    mediaSources: mediaSources ?? this.mediaSources,
    seriesPrimaryImageTag: seriesPrimaryImageTag ?? this.seriesPrimaryImageTag,
    parentPrimaryImageTag: parentPrimaryImageTag ?? this.parentPrimaryImageTag,
    parentLogoImageTag: parentLogoImageTag,
    parentBackdropImageTags:
        parentBackdropImageTags ?? this.parentBackdropImageTags,
    overview: overview ?? this.overview,
    path: path ?? this.path,
    collectionType: collectionType ?? this.collectionType,
    chapters: chapters ?? this.chapters,
    communityRating: communityRating ?? this.communityRating,
    productionYear: productionYear ?? this.productionYear,
    people: people ?? this.people,
    genres: genres ?? this.genres,
    officialRating: officialRating ?? this.officialRating,
    dateCreated: dateCreated ?? this.dateCreated,
    childCount: childCount ?? this.childCount,
    recursiveItemCount: recursiveItemCount ?? this.recursiveItemCount,
    providerIds: providerIds ?? this.providerIds,
  );

  bool get isFolder =>
      type == 'Folder' || type == 'CollectionFolder' || type == 'UserView';
  bool get isMovie => type == 'Movie';
  bool get isEpisode => type == 'Episode';
  bool get isSeries => type == 'Series';
  bool get isMedia => isMovie || isEpisode || type == 'Video' || type == 'MusicVideo';

  String? get primaryImageTag {
    if (imageTags != null) {
      if (imageTags!.containsKey('Primary')) {
        return imageTags!['Primary'] as String?;
      }
      if (imageTags!.containsKey('Thumb')) {
        return imageTags!['Thumb'] as String?;
      }
    }
    return null;
  }

  String? get backdropImageTag {
    if (backdropImageTags != null && backdropImageTags!.isNotEmpty) {
      return backdropImageTags![0] as String?;
    }
    return null;
  }

  String? get thumbImageTag {
    if (imageTags != null && imageTags!.containsKey('Thumb')) {
      return imageTags!['Thumb'] as String?;
    }
    return null;
  }

  String? get logoImageTag {
    if (imageTags != null && imageTags!.containsKey('Logo')) {
      return imageTags!['Logo'] as String?;
    }
    return null;
  }

  /// 获取媒体流信息概要 (如: HEVC MP4 3.50 Mbps)
  String get mediaInfo {
    if (mediaSources == null || mediaSources!.isEmpty) return '';
    final source = mediaSources!.first;
    final video = source.mediaStreams.where((s) => s.isVideo).firstOrNull;
    
    final parts = <String>[];
    if (video?.codec != null) parts.add(video!.codec!.toUpperCase());
    if (source.container != null) parts.add(source.container!.toUpperCase());
    if (source.bitrate != null) {
      parts.add('${(source.bitrate! / 1000000).toStringAsFixed(2)} Mbps');
    }
    // Note: Framerate is usually in a separate field or not always available in standard DTO without deeper parsing
    return parts.join('  ');
  }

  String get displayName {
    if (isEpisode && indexNumber != null) {
      String prefix = '';
      if (parentIndexNumber != null) prefix += 'S$parentIndexNumber';
      prefix += 'E$indexNumber';
      return '$prefix $name';
    }
    return name;
  }

  // --- 媒体源辅助方法 ---

  /// 获取所有视频版本 (用于切换画质/版本)
  List<MediaSource> get videoVersions {
    if (mediaSources == null || mediaSources!.isEmpty) return [];
    return mediaSources!;
  }

  /// 获取当前默认视频源的音频流 (默认只取第一个源的音频流，通常多版本音频流是一致的)
  List<MediaStream> get audioStreams {
    if (mediaSources == null || mediaSources!.isEmpty) return [];
    // 聚合所有源的音频流？通常只需显示当前源的。
    // 这里我们返回第一个源的所有音频流
    return mediaSources!.first.mediaStreams.where((s) => s.isAudio).toList();
  }

  /// 获取所有字幕流
  List<MediaStream> get subtitleStreams {
    if (mediaSources == null || mediaSources!.isEmpty) return [];
    return mediaSources!.first.mediaStreams.where((s) => s.isSubtitle).toList();
  }

  /// 获取剩余观看时间 (单位: 分钟)
  int? get remainingMinutes {
    if (runTimeTicks == null || runTimeTicks! <= 0) return null;
    if (userData == null || userData!.playbackPositionTicks <= 0) return null;

    final remainingTicks =
        runTimeTicks! - userData!.playbackPositionTicks.toInt();
    // 如果剩余时间小于 10 秒，通常认为已经看完或接近尾声，不显示
    if (remainingTicks < 10000000 * 10) return null;

    final minutes = (remainingTicks / 10000000 / 60).round();
    return minutes > 0 ? minutes : 1; // 至少显示 1 分钟
  }

  /// 获取格式化的播放时长 (例: 2小时 15分钟 或 45 分钟)
  String get formattedRunTime {
    if (runTimeTicks == null || runTimeTicks! <= 0) return '';
    
    // 1 tick = 100ns = 10^-7s
    final totalMinutes = (runTimeTicks! / 10000000 / 60).floor();
    if (totalMinutes <= 0) return '';

    if (totalMinutes < 60) {
      return '$totalMinutes 分钟';
    } else {
      final hours = totalMinutes ~/ 60;
      final minutes = totalMinutes % 60;
      if (minutes == 0) return '$hours 小时';
      return '$hours 小时 $minutes 分钟';
    }
  }

  /// 不区分大小写地获取 TMDB ID
  String? get tmdbId {
    if (providerIds == null) return null;
    for (final entry in providerIds!.entries) {
      final key = entry.key.toLowerCase();
      if (key.contains('tmdb') || key.contains('themoviedb')) {
        return entry.value;
      }
    }
    return null;
  }

  @override
  List<Object?> get props => [
        id,
        name,
        type,
        serverId,
        seriesId,
        seriesName,
        parentId,
        indexNumber,
        parentIndexNumber,
        imageTags,
        backdropImageTags,
        userData,
        runTimeTicks,
        mediaSources,
        seriesPrimaryImageTag,
        parentPrimaryImageTag,
        parentLogoImageTag,
        parentBackdropImageTags,
        overview,
        path,
        collectionType,
        chapters,
        communityRating,
        productionYear,
        people,
        genres,
        officialRating,
        dateCreated,
        childCount,
        recursiveItemCount,
        providerIds,
      ];
}

class Chapter {
  Chapter({required this.name, required this.startPositionTicks});

  factory Chapter.fromJson(Map<String, dynamic> json) => Chapter(
    name: (json['Name'] as String?) ?? '',
    startPositionTicks: (json['StartPositionTicks'] as num?)?.toInt() ?? 0,
  );

  final String name;
  final int startPositionTicks;
}

class UserData extends Equatable {
  const UserData({
    this.played = false,
    this.isFavorite = false,
    this.playbackPositionTicks = 0,
    this.playedPercentage = 0,
    this.lastPlayedDate,
    this.unplayedItemCount,
  });

  factory UserData.fromJson(Map<String, dynamic> json) {
    // 调试 LastPlayedDate 字段
    final dynamic lastPlayedDateStr = json['LastPlayedDate'];
    DateTime? lastPlayedDate;
    if (lastPlayedDateStr != null) {
      lastPlayedDate = DateTime.tryParse(lastPlayedDateStr as String);
      debugPrint(
        '📅 UserData.fromJson - LastPlayedDateStr: $lastPlayedDateStr, Parsed: $lastPlayedDate',
      );
    } else {
      debugPrint('📅 UserData.fromJson - LastPlayedDate is null');
    }

    return UserData(
      played: (json['Played'] as bool?) ?? false,
      isFavorite: (json['IsFavorite'] as bool?) ?? false,
      playbackPositionTicks:
          (json['PlaybackPositionTicks'] as num?)?.toDouble() ?? 0.0,
      playedPercentage: (json['PlayedPercentage'] as num?)?.toDouble() ?? 0.0,
      lastPlayedDate: lastPlayedDate,
      unplayedItemCount: json['UnplayedItemCount'] as int?,
    );
  }

  /// 转换为 JSON (用于本地持久化缓存)
  Map<String, dynamic> toJson() => UserDataMapper.toDto(this).toJson();

  UserData copyWith({
    bool? played,
    bool? isFavorite,
    double? playbackPositionTicks,
    double? playedPercentage,
    DateTime? lastPlayedDate,
    int? unplayedItemCount,
  }) =>
      UserData(
        played: played ?? this.played,
        isFavorite: isFavorite ?? this.isFavorite,
        playbackPositionTicks:
            playbackPositionTicks ?? this.playbackPositionTicks,
        playedPercentage: playedPercentage ?? this.playedPercentage,
        lastPlayedDate: lastPlayedDate ?? this.lastPlayedDate,
        unplayedItemCount: unplayedItemCount ?? this.unplayedItemCount,
      );

  final bool played;
  final bool isFavorite;
  final double playbackPositionTicks;
  final double playedPercentage;
  final DateTime? lastPlayedDate;
  final int? unplayedItemCount;

  @override
  List<Object?> get props => [
        played,
        isFavorite,
        playbackPositionTicks,
        playedPercentage,
        lastPlayedDate,
        unplayedItemCount,
      ];
}

class Person {
  Person({
    required this.id,
    required this.name,
    this.role,
    this.type,
    this.primaryImageTag,
  });

  factory Person.fromJson(Map<String, dynamic> json) => Person(
    id: (json['Id'] as String?) ?? '',
    name: (json['Name'] as String?) ?? '',
    role: json['Role'] as String?,
    type: json['Type'] as String?,
    primaryImageTag: json['PrimaryImageTag'] as String?,
  );

  final String id;
  final String name;
  final String? role;
  final String? type; // Actor, Director, etc.
  final String? primaryImageTag;
}
