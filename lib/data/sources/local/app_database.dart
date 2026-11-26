import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

part 'app_database.g.dart';

// API 缓存表定义
@DataClassName('ApiCacheData')
class ApiCaches extends Table {
  TextColumn get cacheKey => text()(); // 缓存键，唯一
  TextColumn get dataJson => text()(); // 缓存内容 (JSON)
  TextColumn get etag => text().nullable()(); // [新增] HTTP ETag
  DateTimeColumn get timestamp => dateTime()(); // 缓存时间戳

  @override
  Set<Column> get primaryKey => {cacheKey};
}

// 播放历史记录表
@DataClassName('PlaybackHistoryData')
class PlaybackHistories extends Table {
  TextColumn get itemId => text()(); // 媒体ID
  TextColumn get name => text().nullable()(); // 名称
  TextColumn get type => text().nullable()(); // 类型 (Movie/Episode)
  TextColumn get primaryImageTag => text().nullable()();
  TextColumn get backdropImageTag => text().nullable()();
  TextColumn get seriesName => text().nullable()();
  TextColumn get seriesId => text().nullable()();
  IntColumn get seasonNumber => integer().nullable()();
  IntColumn get episodeNumber => integer().nullable()();
  IntColumn get positionMs => integer().withDefault(const Constant(0))(); // 播放位置 (ms)
  DateTimeColumn get lastPlayed => dateTime()(); // 最后播放时间
  BoolColumn get isFinished => boolean().withDefault(const Constant(false))(); // 是否播放完成
  BoolColumn get isSynced => boolean().withDefault(const Constant(true))(); // 是否已同步到 Emby

  @override
  Set<Column> get primaryKey => {itemId};
}

// 播放器通用设置表 (Key-Value)
class PlayerSettings extends Table {
  TextColumn get settingKey => text()();
  TextColumn get settingValue => text()(); // 存储 JSON 或简单字符串

  @override
  Set<Column> get primaryKey => {settingKey};
}

// flutter_cache_manager 专用的图片缓存映射表
@DataClassName('CacheObjectData')
class CacheObjects extends Table {
  IntColumn get id => integer().autoIncrement()(); // 自动生成的主键
  TextColumn get url => text()(); // 原始图 URL
  TextColumn get key => text().unique()(); // 哈希键（常用于本地文件名对照）
  TextColumn get eTag => text().nullable()(); // ETag 验证用
  DateTimeColumn get validTill => dateTime().nullable()(); // 过期时间
  DateTimeColumn get touched => dateTime().nullable()(); // 最后访问时间
  IntColumn get length => integer().nullable()(); // 文件大小
  TextColumn get relativePath => text().nullable()(); // 本地相对路径
}

// [核心新增] 结构化媒体项目表
@DataClassName('LocalItemData')
class LocalItems extends Table {
  TextColumn get id => text()(); // Emby ItemId
  TextColumn get serverId => text().nullable()();
  TextColumn get parentId => text().nullable()(); // 父级ID，用于快速加载文件夹/媒体库
  TextColumn get seriesId => text().nullable()(); // 剧集ID，用于快速加载单季/单集
  
  TextColumn get name => text()();
  TextColumn get type => text()(); // Movie, Series, Season, Episode...
  TextColumn get overview => text().nullable()();
  
  RealColumn get communityRating => real().nullable()();
  IntColumn get productionYear => integer().nullable()();
  IntColumn get indexNumber => integer().nullable()(); // 集号
  IntColumn get parentIndexNumber => integer().nullable()(); // 季号
  IntColumn get runTimeTicks => integer().nullable()();

  // 复杂对象存储为 JSON
  TextColumn get imageTags => text().nullable()(); 
  TextColumn get backdropImageTags => text().nullable()();
  TextColumn get userData => text().nullable()(); 
  TextColumn get mediaSources => text().nullable()();
  TextColumn get providerIds => text().nullable()();
  
  // 元数据
  DateTimeColumn get lastSynced => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}

@DriftDatabase(tables: [ApiCaches, PlaybackHistories, PlayerSettings, CacheObjects, LocalItems])
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());
  AppDatabase.forTesting(super.e);

  @override
  int get schemaVersion => 6;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
      await customStatement('CREATE INDEX IF NOT EXISTS idx_local_items_parent_synced ON local_items (parent_id, last_synced);');
      await customStatement('CREATE INDEX IF NOT EXISTS idx_local_items_parent_name ON local_items (parent_id, name);');
      await customStatement('CREATE INDEX IF NOT EXISTS idx_local_items_series ON local_items (series_id);');
      await customStatement('CREATE INDEX IF NOT EXISTS idx_local_items_series_index ON local_items (series_id, index_number);');
      await customStatement('CREATE INDEX IF NOT EXISTS idx_api_caches_timestamp ON api_caches (timestamp);');
      await customStatement('CREATE INDEX IF NOT EXISTS idx_playback_histories_last_played ON playback_histories (last_played);');
      await customStatement('CREATE INDEX IF NOT EXISTS idx_cache_objects_touched ON cache_objects (touched);');
    },
    onUpgrade: (m, from, to) async {
      // v1 → v2: 新增图片缓存表 cache_objects
      if (from < 2) {
        await m.createTable(cacheObjects);
      }
      // v2 → v3: 新增结构化项目表 local_items
      if (from < 3) {
        await m.createTable(localItems);
      }
      // v3 → v4: ApiCaches 新增 etag 列
      if (from < 4) {
        // 使用 try-catch 保护，防止因开发阶段 schema 状态不一致（如列已存在但版本未增加）导致的崩溃
        try {
          await m.addColumn(apiCaches, apiCaches.etag);
        } catch (e) {
          if (!e.toString().contains('duplicate column name')) {
            rethrow;
          }
        }
      }
      // v4 → v5: 针对 LocalItems 表 ParentId + lastSynced / name 增加复合索引
      if (from < 5) {
        await customStatement('CREATE INDEX IF NOT EXISTS idx_local_items_parent_synced ON local_items (parent_id, last_synced);');
        await customStatement('CREATE INDEX IF NOT EXISTS idx_local_items_parent_name ON local_items (parent_id, name);');
      }
      // v5 → v6: 针对高频查询增加复合索引与常用排序列索引
      if (from < 6) {
        await customStatement('CREATE INDEX IF NOT EXISTS idx_local_items_series ON local_items (series_id);');
        await customStatement('CREATE INDEX IF NOT EXISTS idx_local_items_series_index ON local_items (series_id, index_number);');
        await customStatement('CREATE INDEX IF NOT EXISTS idx_api_caches_timestamp ON api_caches (timestamp);');
        await customStatement('CREATE INDEX IF NOT EXISTS idx_playback_histories_last_played ON playback_histories (last_played);');
        await customStatement('CREATE INDEX IF NOT EXISTS idx_cache_objects_touched ON cache_objects (touched);');
      }
    },
  );

  // 1. 获取缓存
  Future<ApiCacheData?> getCache(String key) =>
      (select(apiCaches)..where((t) => t.cacheKey.equals(key))).getSingleOrNull();

  // 2. 添加/更新缓存
  Future<void> saveCache(String key, String data, DateTime time) =>
      into(apiCaches).insertOnConflictUpdate(
        ApiCachesCompanion.insert(
          cacheKey: key,
          dataJson: data,
          timestamp: time,
        ),
      );

  // 2.1 添加/更新缓存 (包含 ETag)
  Future<void> saveCacheWithEtag(String key, String data, String? etag, DateTime time) =>
      into(apiCaches).insertOnConflictUpdate(
        ApiCachesCompanion.insert(
          cacheKey: key,
          dataJson: data,
          etag: Value(etag),
          timestamp: time,
        ),
      );

  // 3. 删除指定缓存
  Future<int> deleteCache(String key) =>
      (delete(apiCaches)..where((t) => t.cacheKey.equals(key))).go();

  // 4. 清理路径匹配的缓存 (类似 Hive 的 keys.where(...))
  Future<int> clearCacheForPath(String pathPrefix) =>
      (delete(apiCaches)..where((t) => t.cacheKey.like('%$pathPrefix%'))).go();

  // 5. 获取所有缓存并按时间排序 (用于 LRU 清理)
  Future<List<ApiCacheData>> getAllCachesSorted() =>
      (select(apiCaches)..orderBy([(t) => OrderingTerm(expression: t.timestamp)])).get();

  // 6. 清空所有 API 缓存 (临时数据)
  Future<int> clearApiCaches() => delete(apiCaches).go();

  // --- 播放历史 (PlaybackHistory) ---

  Future<PlaybackHistoryData?> getPlaybackHistory(String id) =>
      (select(playbackHistories)..where((t) => t.itemId.equals(id))).getSingleOrNull();

  Future<void> savePlaybackHistory(PlaybackHistoriesCompanion entry) =>
      into(playbackHistories).insertOnConflictUpdate(entry);

  Future<int> deletePlaybackHistory(String id) =>
      (delete(playbackHistories)..where((t) => t.itemId.equals(id))).go();

  Future<List<PlaybackHistoryData>> getAllPlaybackHistory() =>
      (select(playbackHistories)..orderBy([(t) => OrderingTerm(expression: t.lastPlayed, mode: OrderingMode.desc)])).get();

  Future<List<PlaybackHistoryData>> getUnsyncedHistory() =>
      (select(playbackHistories)..where((t) => t.isSynced.equals(false))).get();

  Future<int> clearAllPlaybackHistory() => delete(playbackHistories).go();

  // --- 播放器设置 (PlayerSettings) ---

  Future<String?> getPlayerSetting(String key) async {
    final row = await (select(playerSettings)..where((t) => t.settingKey.equals(key))).getSingleOrNull();
    return row?.settingValue;
  }

  Future<void> savePlayerSetting(String key, String value) =>
      into(playerSettings).insertOnConflictUpdate(
        PlayerSettingsCompanion.insert(settingKey: key, settingValue: value),
      );

  Future<int> deletePlayerSetting(String key) =>
      (delete(playerSettings)..where((t) => t.settingKey.equals(key))).go();

  // --- 图片缓存表 CacheInfoRepository 操作 ---

  Future<CacheObjectData?> getCacheObject(String key) =>
      (select(cacheObjects)..where((t) => t.key.equals(key))).getSingleOrNull();

  Future<List<CacheObjectData>> getAllCacheObjects() => select(cacheObjects).get();

  Future<int> insertCacheObject(CacheObjectsCompanion entry) =>
      into(cacheObjects).insert(entry);

  Future<int> updateCacheObject(CacheObjectsCompanion entry) =>
      (update(cacheObjects)..where((t) => t.id.equals(entry.id.value))).write(entry);

  Future<int> deleteCacheObject(int id) =>
      (delete(cacheObjects)..where((t) => t.id.equals(id))).go();

  Future<int> deleteAllCacheObjects(Iterable<int> ids) =>
      (delete(cacheObjects)..where((t) => t.id.isIn(ids))).go();

  Future<List<CacheObjectData>> getOldCacheObjects(DateTime before) =>
      (select(cacheObjects)..where((t) => t.touched.isSmallerThanValue(before))).get();

  // --- 结构化项目 (LocalItems) ---

  Future<LocalItemData?> getLocalItem(String id) =>
      (select(localItems)..where((t) => t.id.equals(id))).getSingleOrNull();

  Future<List<LocalItemData>> getLocalItemsByParent(String parentId) =>
      (select(localItems)..where((t) => t.parentId.equals(parentId))).get();

  Future<List<LocalItemData>> getLocalItemsBySeries(String seriesId) =>
      (select(localItems)..where((t) => t.seriesId.equals(seriesId))).get();

  Future<void> saveLocalItem(LocalItemsCompanion entry) =>
      into(localItems).insertOnConflictUpdate(entry);

  Future<void> saveLocalItems(List<LocalItemsCompanion> entries) async {
    await batch((batch) {
      batch.insertAllOnConflictUpdate(localItems, entries);
    });
  }

  Future<int> deleteLocalItem(String id) =>
      (delete(localItems)..where((t) => t.id.equals(id))).go();

  Future<int> clearLocalItems() => delete(localItems).go();

  /// 异步执行 SQLite 碎片整理，释放被删除数据占用的磁盘空间
  Future<void> vacuum() async {
    await customStatement('VACUUM');
  }
}

LazyDatabase _openConnection() => LazyDatabase(() async {
    final dbFolder = await getApplicationDocumentsDirectory();
    final file = File(p.join(dbFolder.path, 'app_database.sqlite'));
    return NativeDatabase.createInBackground(file);
  });
