import 'dart:io';
import 'dart:isolate';

import 'package:dio/dio.dart';
import 'package:drift/drift.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:path_provider/path_provider.dart';
import 'package:xremby/core/di/service_locator.dart';
import 'package:xremby/core/network/http_client.dart';
import 'package:xremby/core/services/update_service.dart';
import 'package:xremby/data/sources/local/app_database.dart';
import 'package:xremby/shared/utils/logger.dart';

/// 自定义 Dio 文件服务，支持自动重试与重定向 (由 Dio 拦截器处理)
class EmbyHttpFileService extends FileService {
  EmbyHttpFileService({LogService? logger}) : _logger = logger;

  final LogService? _logger;

  @override
  Future<FileServiceResponse> get(
    String url, {
    Map<String, String>? headers,
  }) async {
    try {
      final dio = HttpClient().dio;
      
      // [优化] 统一 User-Agent 并合并 Headers
      final options = Options(
        headers: Map<String, String>.from(headers ?? {}),
        responseType: ResponseType.bytes,
        // 允许重定向，Dio 默认已开启并在 HttpClient 中配置为 5 次
      );
      
      options.headers!.putIfAbsent('User-Agent', () => 'xremby/1.0.0 (EmbyMobile/1.0)');

      final response = await dio.get<List<int>>(
        url,
        options: options,
      );

      return DioFileServiceResponse(response);
    } catch (e) {
      _logger?.e('❌ [ImageCache] 加载失败: $url', error: e);
      rethrow;
    }
  }
}

/// Dio 响应适配器，对接 flutter_cache_manager
class DioFileServiceResponse implements FileServiceResponse {
  DioFileServiceResponse(this._response);

  final Response<List<int>> _response;

  @override
  Stream<List<int>> get content => Stream.value(_response.data ?? []);

  @override
  int get statusCode => _response.statusCode ?? 200;

  @override
  String? get eTag => _response.headers.value('etag');

  @override
  int? get contentLength => _response.data?.length;

  @override
  DateTime get validTill {
    // 从 Cache-Control 解析有效期，默认 7 天
    final cacheControl = _response.headers.value('cache-control');
    if (cacheControl != null) {
      final maxAgeMatch = RegExp(r'max-age=(\d+)').firstMatch(cacheControl);
      if (maxAgeMatch != null) {
        final maxAge = int.parse(maxAgeMatch.group(1)!);
        return DateTime.now().add(Duration(seconds: maxAge));
      }
    }
    return DateTime.now().add(const Duration(days: 7));
  }

  Map<String, String> get headers {
    final map = <String, String>{};
    _response.headers.forEach((name, values) {
      map[name] = values.join(', ');
    });
    return map;
  }

  @override
  String get fileExtension {
    final contentType = _response.headers.value('content-type');
    if (contentType != null) {
      if (contentType.contains('image/jpeg')) return '.jpg';
      if (contentType.contains('image/png')) return '.png';
      if (contentType.contains('image/webp')) return '.webp';
      if (contentType.contains('image/gif')) return '.gif';
    }
    return '.bin';
  }
}

/// Emby 图片缓存管理服务
///
/// 统一管理应用中的图片缓存策略
class EmbyCacheManager {
  EmbyCacheManager({required LogService logger}) : _logger = logger {
    _cacheManager = CacheManager(
      Config(
        imageCacheFolderName,
        // [性能优化] 使用 DriftCacheInfoRepository 完全取代默认的 sqflite
        // 统一走项目本身的 Drift 引擎，节约内存与包体积
        stalePeriod: const Duration(days: 30),
        maxNrOfCacheObjects: 10000,
        repo: DriftCacheInfoRepository(),
        fileService: EmbyHttpFileService(logger: _logger),
      ),
    );

    _logger.i('EmbyCacheManager 初始化完成 (Drift 存储后端)');
  }
  /// 图片缓存存放的子文件夹名称
  static const String imageCacheFolderName = 'emby_image_cache';

  final LogService _logger;
  late final CacheManager _cacheManager;

  /// 获取 CacheManager 实例
  CacheManager get cacheManager => _cacheManager;

  /// 清空所有缓存
  Future<void> emptyCache() async {
    try {
      _logger.i('开始清空图片缓存...');
      await _cacheManager.emptyCache();
      _logger.i('图片缓存已清空');
    } catch (e) {
      _logger.e('清空图片缓存失败: $e');
      rethrow;
    }
  }

  /// 获取缓存大小（字节）
  Future<int> getCacheSize() async {
    try {
      final store = _cacheManager.store;
      final fileSystem = store.fileSystem;
      // 尝试获取缓存目录，如果 store 内部因仓库损坏报错，此处捕获
      final cacheDir = await fileSystem
          .createFile('temp')
          .then((f) => f.parent);
      int totalSize = 0;

      await for (final file in cacheDir.list()) {
        if (file is File) {
          try {
            final stat = await file.stat();
            totalSize += stat.size;
          } catch (e) {
            _logger.w('获取文件大小失败: $e');
          }
        }
      }

      _logger.d('当前缓存大小: ${_formatBytes(totalSize)}');
      return totalSize;
    } catch (e) {
      _logger.e('获取缓存大小失败: $e');
      return 0;
    }
  }

  /// 清理过期缓存
  Future<void> cleanOldCache() async {
    try {
      _logger.i('开始清理过期缓存...');
      // CacheManager 会自动清理过期缓存
      final store = _cacheManager.store;
      final fileSystem = store.fileSystem;
      // 手动删除文件系统中的过期文件
      final cacheDir = await fileSystem
          .createFile('temp')
          .then((f) => f.parent);
      final files = await cacheDir.list().toList();
      int deletedCount = 0;

      for (final file in files) {
        if (file is File) {
          try {
            final stat = await file.stat();
            final age = DateTime.now().difference(stat.modified);
            // 删除超过30天的文件
            if (age.inDays > 30) {
              await file.delete();
              deletedCount++;
            }
          } catch (e) {
            _logger.w('删除过期文件失败: $e');
          }
        }
      }

      _logger.i('过期缓存已清理，删除了 $deletedCount 个文件');
    } catch (e) {
      _logger.e('清理过期缓存失败: $e');
    }
  }

  /// 格式化字节数为可读字符串
  String _formatBytes(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(2)} KB';
    }
    if (bytes < 1024 * 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(2)} MB';
    }
    return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB';
  }

  /// 获取格式化的缓存大小字符串
  Future<String> getFormattedCacheSize() async {
    final size = await getCacheSize();
    return _formatBytes(size);
  }

  /// 检查并限制缓存大小
  ///
  /// 如果缓存超过限制，清理最旧的文件
  Future<void> enforceMaxCacheSize({int maxSizeMB = 500}) async {
    try {
      final currentSize = await getCacheSize();
      final maxSize = maxSizeMB * 1024 * 1024;

      if (currentSize > maxSize) {
        _logger.w(
          '缓存大小超限: ${_formatBytes(currentSize)} > ${_formatBytes(maxSize)}',
        );

        // 获取所有文件并按修改时间排序
        final store = _cacheManager.store;
        final fileSystem = store.fileSystem;
        final cacheDir = await fileSystem
            .createFile('temp')
            .then((f) => f.parent);
        final files = <File, DateTime>{};

        await for (final entity in cacheDir.list()) {
          if (entity is File) {
            try {
              final stat = await entity.stat();
              files[entity as File] = stat.modified;
            } catch (e) {
              _logger.w('获取文件信息失败: $e');
            }
          }
        }

        // 按时间排序（最旧的在前）
        final sortedFiles = files.entries.toList()
          ..sort((a, b) => a.value.compareTo(b.value));

        // 删除文件直到低于限制
        int deletedSize = 0;
        int deletedCount = 0;

        for (final entry in sortedFiles) {
          if (currentSize - deletedSize <= maxSize * 0.8) break; // 降到80%

          try {
            final stat = entry.key.statSync();
            await entry.key.delete();
            deletedSize += stat.size;
            deletedCount++;
          } catch (e) {
            _logger.w('删除缓存文件失败: $e');
          }
        }

        _logger.i(
          '缓存大小限制完成: 删除了 $deletedCount 个文件, 释放 ${_formatBytes(deletedSize)}',
        );
      }
    } catch (e) {
      _logger.e('限制缓存大小失败: $e');
    }
  }

  /// 获取缓存统计信息
  Future<Map<String, dynamic>> getCacheStats() async {
    try {
      final size = await getCacheSize();
      final store = _cacheManager.store;
      final fileSystem = store.fileSystem;
      final cacheDir = await fileSystem
          .createFile('temp')
          .then((f) => f.parent);

      int fileCount = 0;
      await for (final file in cacheDir.list()) {
        if (file is File) fileCount++;
      }

      return {
        'size': size,
        'formattedSize': _formatBytes(size),
        'fileCount': fileCount,
        'cacheKey': imageCacheFolderName,
      };
    } catch (e) {
      _logger.e('获取缓存统计失败: $e');
      return {};
    }
  }

  /// 一键清理所有临时数据 (不包含必要数据如播放记录/设置)
  Future<void> clearAllTemporaryData({
    required AppDatabase database,
    required UpdateService updateService,
  }) async {
    try {
      _logger.i('🚀 开始一键全量清理临时数据');

      // 1. 图片缓存 (CacheManager)
      await emptyCache();

      // 2. API 响应缓存 (Drift)
      await database.clearApiCaches();


      // 4. 远程更新临时文件 (UpdateService)
      await updateService.clearDownloadedUpdates();

      // 5. 额外清理系统级临时目录 (放入后台 Isolate 避免阻塞 UI)
      final tempDir = await getTemporaryDirectory();
      await Isolate.run(() => _clearTempDirectorySync(tempDir.path));

      // 6. 底层异步调度 SQLite 碎片整理，释放被清理的大量缓存空间
      database.vacuum().then((_) {
        _logger.i('✅ SQLite VACUUM 碎片整理成功');
      }).catchError((Object e) {
        _logger.w('⚠️ SQLite VACUUM 碎片整理失败: $e');
      });

      _logger.i('✅ 临时数据清理完成');
    } catch (e) {
      _logger.e('一键清理失败: $e');
      rethrow;
    }
  }
}

/// 将 flutter_cache_manager 的底层查询映射到项目中本来就有的 Drift ORM 引擎上
class DriftCacheInfoRepository extends CacheInfoRepository {
  final AppDatabase _db = locator<AppDatabase>();

  @override
  Future<bool> open() async => true;

  @override
  Future<dynamic> updateOrInsert(CacheObject cacheObject) async {
    final entry = CacheObjectsCompanion(
      url: Value(cacheObject.url),
      key: Value(cacheObject.key),
      eTag: Value(cacheObject.eTag ?? ''),
      validTill: Value(cacheObject.validTill),
      touched: Value(cacheObject.touched),
      length: Value(cacheObject.length ?? 0),
      relativePath: Value(cacheObject.relativePath),
    );

    if (cacheObject.id != null) {
      await _db.updateCacheObject(entry.copyWith(id: Value(cacheObject.id!)));
    } else {
      await _db.insertCacheObject(entry);
    }
  }

  @override
  Future<CacheObject> insert(CacheObject cacheObject, {bool setTouchedToNow = true}) async {
    final now = DateTime.now();
    final entry = CacheObjectsCompanion.insert(
      url: cacheObject.url,
      key: cacheObject.key,
      eTag: Value(cacheObject.eTag ?? ''),
      validTill: Value(cacheObject.validTill),
      touched: Value(setTouchedToNow ? now : cacheObject.touched),
      length: Value(cacheObject.length ?? 0),
      relativePath: Value(cacheObject.relativePath),
    );
    final id = await _db.insertCacheObject(entry);

    return CacheObject(
      cacheObject.url,
      key: cacheObject.key,
      relativePath: cacheObject.relativePath,
      validTill: cacheObject.validTill,
      eTag: cacheObject.eTag,
      length: cacheObject.length,
      id: id,
      touched: setTouchedToNow ? now : cacheObject.touched,
    );
  }

  @override
  Future<CacheObject?> get(String key) async {
    final data = await _db.getCacheObject(key);
    if (data == null) return null;
    return CacheObject(
      data.url,
      key: data.key,
      relativePath: data.relativePath ?? '',
      validTill: data.validTill ?? DateTime.now(),
      eTag: data.eTag,
      length: data.length,
      id: data.id,
      touched: data.touched,
    );
  }

  @override
  Future<int> delete(int id) => _db.deleteCacheObject(id);

  @override
  Future<int> deleteAll(Iterable<int> ids) => _db.deleteAllCacheObjects(ids);

  @override
  Future<int> update(CacheObject cacheObject, {bool setTouchedToNow = true}) async {
    if (cacheObject.id == null) return 0;
    final now = DateTime.now();
    final entry = CacheObjectsCompanion(
      id: Value(cacheObject.id!),
      url: Value(cacheObject.url),
      key: Value(cacheObject.key),
      eTag: Value(cacheObject.eTag ?? ''),
      validTill: Value(cacheObject.validTill),
      touched: Value(setTouchedToNow ? now : cacheObject.touched),
      length: Value(cacheObject.length ?? 0),
      relativePath: Value(cacheObject.relativePath),
    );
    await _db.updateCacheObject(entry);
    return 1;
  }

  @override
  Future<List<CacheObject>> getAllObjects() async {
    final list = await _db.getAllCacheObjects();
    return list.map((data) => CacheObject(
      data.url,
      key: data.key,
      relativePath: data.relativePath ?? '',
      validTill: data.validTill ?? DateTime.now(),
      eTag: data.eTag,
      length: data.length,
      id: data.id,
      touched: data.touched,
    )).toList();
  }

  @override
  Future<List<CacheObject>> getObjectsOverCapacity(int capacity) async {
    final list = await _db.getAllCacheObjects();
    list.sort((a, b) {
      final tA = a.touched ?? DateTime.fromMillisecondsSinceEpoch(0);
      final tB = b.touched ?? DateTime.fromMillisecondsSinceEpoch(0);
      return tB.compareTo(tA);
    });
    if (list.length <= capacity) return [];
    
    return list.skip(capacity).map((data) => CacheObject(
      data.url,
      key: data.key,
      relativePath: data.relativePath ?? '',
      validTill: data.validTill ?? DateTime.now(),
      eTag: data.eTag,
      length: data.length,
      id: data.id,
      touched: data.touched,
    )).toList();
  }

  @override
  Future<List<CacheObject>> getOldObjects(Duration maxAge) async {
    final now = DateTime.now();
    final threshold = now.subtract(maxAge);
    final oldList = await _db.getOldCacheObjects(threshold);
    return oldList.map((data) => CacheObject(
      data.url,
      key: data.key,
      relativePath: data.relativePath ?? '',
      validTill: data.validTill ?? DateTime.now(),
      eTag: data.eTag,
      length: data.length,
      id: data.id,
      touched: data.touched,
    )).toList();
  }

  @override
  Future<bool> close() async => true;

  @override
  Future<bool> deleteDataFile() async {
    await _db.deleteAllCacheObjects((await _db.getAllCacheObjects()).map((e) => e.id));
    return true;
  }
  
  @override
  Future<bool> exists() async => true;
}

void _clearTempDirectorySync(String dirPath) {
  try {
    final dir = Directory(dirPath);
    if (!dir.existsSync()) return;
    for (final entity in dir.listSync()) {
      try {
        entity.deleteSync(recursive: true);
      } catch (_) {}
    }
  } catch (_) {}
}
