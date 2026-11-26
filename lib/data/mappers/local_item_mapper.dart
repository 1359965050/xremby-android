import 'dart:convert';
import 'package:drift/drift.dart';
import 'package:xremby/data/mappers/user_data_mapper.dart';
import 'package:xremby/data/models/emby_item.dart';
import 'package:xremby/data/models/media_source.dart';
import 'package:xremby/data/sources/local/app_database.dart';

/// 负责 AppDatabase (Drift) 的 LocalItemData 与领域模型 EmbyItem 之间的转换
class LocalItemMapper {
  /// 将数据库行转换为领域模型
  static EmbyItem toDomain(LocalItemData row) {
    // 解析 JSON 字段
    Map<String, dynamic>? imageTags;
    if (row.imageTags != null) {
      try {
        imageTags = jsonDecode(row.imageTags!) as Map<String, dynamic>;
      } catch (_) {}
    }

    List<dynamic>? backdropImageTags;
    if (row.backdropImageTags != null) {
      try {
        backdropImageTags = jsonDecode(row.backdropImageTags!) as List<dynamic>;
      } catch (_) {}
    }

    UserData? userData;
    if (row.userData != null) {
      try {
        userData = UserData.fromJson(jsonDecode(row.userData!) as Map<String, dynamic>);
      } catch (_) {}
    }

    List<MediaSource>? mediaSources;
    if (row.mediaSources != null) {
      try {
        final List<dynamic> list = jsonDecode(row.mediaSources!) as List<dynamic>;
        mediaSources = list.map((e) => MediaSource.fromJson(e as Map<String, dynamic>)).toList();
      } catch (_) {}
    }

    Map<String, String>? providerIds;
    if (row.providerIds != null) {
      try {
        providerIds = Map<String, String>.from(jsonDecode(row.providerIds!) as Map);
      } catch (_) {}
    }

    return EmbyItem(
      id: row.id,
      name: row.name,
      type: row.type,
      serverId: row.serverId,
      parentId: row.parentId,
      seriesId: row.seriesId,
      indexNumber: row.indexNumber,
      parentIndexNumber: row.parentIndexNumber,
      overview: row.overview,
      communityRating: row.communityRating,
      productionYear: row.productionYear,
      runTimeTicks: row.runTimeTicks,
      imageTags: imageTags,
      backdropImageTags: backdropImageTags,
      userData: userData,
      mediaSources: mediaSources,
      providerIds: providerIds,
      dateCreated: row.lastSynced, // 使用最后同步时间作为本地参考
    );
  }

  /// 将领域模型转换为数据库 Companion (用于插入/更新)
  static LocalItemsCompanion toCompanion(EmbyItem item) => LocalItemsCompanion.insert(
      id: item.id,
      name: item.name,
      type: item.type,
      serverId: Value(item.serverId),
      parentId: Value(item.parentId),
      seriesId: Value(item.seriesId),
      overview: Value(item.overview),
      communityRating: Value(item.communityRating),
      productionYear: Value(item.productionYear),
      indexNumber: Value(item.indexNumber),
      parentIndexNumber: Value(item.parentIndexNumber),
      runTimeTicks: Value(item.runTimeTicks),
      imageTags: Value(item.imageTags != null ? jsonEncode(item.imageTags) : null),
      backdropImageTags: Value(item.backdropImageTags != null ? jsonEncode(item.backdropImageTags) : null),
      userData: Value(item.userData != null ? jsonEncode(UserDataMapper.toDto(item.userData!).toJson()) : null),
      mediaSources: Value(item.mediaSources != null ? jsonEncode(item.mediaSources!.map((e) => e.toJson()).toList()) : null),
      providerIds: Value(item.providerIds != null ? jsonEncode(item.providerIds) : null),
      lastSynced: Value(DateTime.now()),
    );

  static List<EmbyItem> toDomainList(List<LocalItemData> rows) =>
      rows.map(toDomain).toList();

  static List<LocalItemsCompanion> toCompanionList(List<EmbyItem> items) =>
      items.map(toCompanion).toList();
}
