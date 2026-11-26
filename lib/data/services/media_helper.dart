import 'dart:async';
import 'dart:io' as io;
import 'package:dio/dio.dart';
import 'package:dio/io.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:xremby/core/di/service_locator.dart';
import 'package:xremby/data/models/emby_item.dart';
import 'package:xremby/shared/utils/logger.dart';

/// MediaHelper - 媒体助手类
/// 负责URL生成、直连检测、下载管理等媒体相关辅助功能
class MediaHelper {
  MediaHelper() {
    _dio = Dio(
      BaseOptions(
        connectTimeout: const Duration(seconds: 8),
        sendTimeout: const Duration(seconds: 8),
        receiveTimeout: const Duration(seconds: 8),
        validateStatus: (status) => status != null && status < 600,
      ),
    );
    _dio.httpClientAdapter = IOHttpClientAdapter(
      createHttpClient: () {
        final client = io.HttpClient();
        // 禁用持久连接复用，防止网络切换后复用到旧网络接口的死 Socket
        client.idleTimeout = Duration.zero;
        client.maxConnectionsPerHost = 4;
        return client;
      },
    );
  }

  late final Dio _dio;

  /// [新增] 用于秒播优化的地址缓存 (itemId -> (url, expiry))
  final Map<String, (String, DateTime)> _resolvedUrlCache = {};

  /// [新增] 用于合并并发解析请求的 Future 缓存 (防止重复的网络请求和直链探测)
  final Map<String, Future<String>> _pendingResolutions = {};

  // Emby服务器配置
  String get baseUrl {
    final String url = locator.authService.baseUrl ?? '';
    if (url.isEmpty) {
      debugPrint('⚠️ MediaHelper.baseUrl: AuthService.baseUrl 为空!');
      debugPrint('   isLoggedIn: ${locator.authService.isLoggedIn.value}');
    }
    return url;
  }

  String get apiKey => locator.authService.accessToken ?? '';
  
  /// [新增] 统一的播放 HTTP 请求头 (确保全平台一致性)
  Map<String, String> getPlaybackHeaders({String? url}) {
    final Map<String, String> headers = {
      'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36',
      'Accept': '*/*',
    };
    
    final authBaseUrl = baseUrl;
    
    // [优化] 防盗链处理：如果是第三方直链（如 Alist/网盘），不应发送 Emby 服务器的 Referer
    bool isExternalDirectLink = false;
    if (url != null && url.startsWith('http')) {
      try {
        final uri = Uri.parse(url);
        final host = uri.host.toLowerCase();
        
        // 夸克网盘防盗链与 UA 识别优化：仅针对官方网盘域名，中转代理服务器不需要此请求头
        if (host.contains('quark.cn') || host.contains('quark.com') || host.contains('quark.net')) {
          headers['User-Agent'] = 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) quark-cloud-drive/2.5.20 Chrome/100.0.4896.160 Electron/18.3.5.4-b478491100 Safari/537.36 Channel/pckk_other_ch';
          headers['Referer'] = 'https://pan.quark.cn/';
        }
        
        if (authBaseUrl.isNotEmpty) {
          final baseUri = Uri.parse(authBaseUrl);
          // 只要域名不一致，或者端口不一致，都认定为是外部直链
          if (host != baseUri.host || uri.port != baseUri.port) {
            isExternalDirectLink = true;
          }
        }
      } catch (_) {}
    }

    if (authBaseUrl.isNotEmpty && !isExternalDirectLink) {
      headers['Referer'] = authBaseUrl;
      headers['Origin'] = authBaseUrl;
      headers['X-Requested-With'] = 'com.xianren.xremby';
    }
    
    if (kDebugMode && url != null) {
      debugPrint(
        'MediaHelper: 🔑 [PlaybackHeaders] URL: ${LogService.redactUrl(url, maskHost: true)}',
      );
      debugPrint(
        'MediaHelper: 🔑 [PlaybackHeaders] HeaderKeys: ${headers.keys.toList()}',
      );
    }
    
    return headers;
  }

  // --- 核心功能：统一地址解析 ---

  Future<String> resolveRemoteUrl(
    EmbyItem item, {
    String? mediaSourceId,
    int? audioStreamIndex,
    int? subtitleStreamIndex,
    bool forceRefresh = false,
  }) async {
    // 0. 基础过滤：仅对媒体项目进行解析
    if (!item.isMedia) return '';

    final cacheKey = mediaSourceId != null ? '${item.id}_$mediaSourceId' : item.id;

    // 1. 强制刷新时丢弃可能挂在旧网络上的 in-flight 请求与缓存
    final now = DateTime.now();
    if (forceRefresh) {
      _pendingResolutions.remove(cacheKey);
      _resolvedUrlCache.remove(cacheKey);
      debugPrint('MediaHelper: ♻️ 强制刷新地址缓存: ${item.name} ($mediaSourceId)');
    } else if (_pendingResolutions.containsKey(cacheKey)) {
      // 优先合并并发请求：如果已有相同的解析任务在进行，直接复用它的 Future
      debugPrint('MediaHelper: 🔄 合并并发解析请求: ${item.name} ($mediaSourceId)');
      return _pendingResolutions[cacheKey]!;
    } else if (_resolvedUrlCache.containsKey(cacheKey)) {
      final (cachedUrl, expiry) = _resolvedUrlCache[cacheKey]!;
      if (now.isBefore(expiry)) {
        debugPrint('MediaHelper: 🚀 [秒播] 命中地址缓存: ${item.name} ($mediaSourceId)');
        return cachedUrl;
      } else {
        _resolvedUrlCache.remove(cacheKey);
      }
    }

    // 3. 将解析任务包装为共享 Future
    final Future<String> resolveFuture = _doResolveRemoteUrl(
      item,
      mediaSourceId: mediaSourceId,
      audioStreamIndex: audioStreamIndex,
      subtitleStreamIndex: subtitleStreamIndex,
    );

    _pendingResolutions[cacheKey] = resolveFuture;

    try {
      final String resolvedUrl = await resolveFuture;
      return resolvedUrl;
    } finally {
      // 仅移除当前对应的任务，防止旧请求覆盖或误删刷新后的新任务
      if (identical(_pendingResolutions[cacheKey], resolveFuture)) {
        _pendingResolutions.remove(cacheKey);
      }
    }
  }

  /// [新增] 核心的异步远程解析逻辑，供 resolveRemoteUrl 内部调用
  Future<String> _doResolveRemoteUrl(
    EmbyItem item, {
    String? mediaSourceId,
    int? audioStreamIndex,
    int? subtitleStreamIndex,
  }) async {
    final cacheKey = mediaSourceId != null ? '${item.id}_$mediaSourceId' : item.id;

    // 1. 尝试获取直链 (Direct Play)
    // 这一步对于 STRM 文件、Alist 挂载或网盘直连非常重要
    try {
      debugPrint('MediaHelper: 🔍 正在获取 PlaybackInfo...');
      final playbackInfo = await locator.embyRepository.getPlaybackInfo(
        item.id,
      );

      if (playbackInfo.isEmpty) {
        debugPrint('MediaHelper: ⚠️ PlaybackInfo 为空');
      } else {
        final mediaSources = playbackInfo['MediaSources'] as List?;
        if (mediaSources == null || mediaSources.isEmpty) {
          debugPrint('MediaHelper: ⚠️ MediaSources 为空');
        } else {
          final Map<String, dynamic> firstSource;
          if (mediaSourceId != null) {
            firstSource =
                mediaSources.firstWhere(
                      (s) => s['Id'] == mediaSourceId,
                      orElse: () => mediaSources.first,
                    )
                    as Map<String, dynamic>;
          } else {
            firstSource = mediaSources.first as Map<String, dynamic>;
          }
          final path = firstSource['Path'];
          final directStreamUrl = firstSource['DirectStreamUrl'];
          final id = firstSource['Id'];
          debugPrint(
            'MediaHelper: 📦 关键字段 → Path: $path, DirectStreamUrl: $directStreamUrl, Id: $id',
          );

          // 1. 检查 DirectStreamUrl
          final String? serverUrl = firstSource['DirectStreamUrl'] as String?;
          if (serverUrl != null && serverUrl.isNotEmpty) {
            String fullUrl = serverUrl;
            if (!fullUrl.startsWith('http')) {
              fullUrl = baseUrl.endsWith('/')
                  ? '$baseUrl${fullUrl.startsWith('/') ? fullUrl.substring(1) : fullUrl}'
                  : '$baseUrl${fullUrl.startsWith('/') ? fullUrl : '/$fullUrl'}';
            }
            if (!fullUrl.contains('api_key=')) {
              fullUrl += '${fullUrl.contains('?') ? '&' : '?'}api_key=$apiKey';
            }
            debugPrint('MediaHelper: ✅ 使用 DirectStreamUrl');
            final normalized = _normalizeUrl(fullUrl);
            setResolvedUrl(item.id, normalized);
            return normalized;
          }

          // 2. 检查直链字段 (STRM/Alist)
          final String? directUrl = _extractDirectUrl(firstSource);
          if (directUrl != null) {
            if (kDebugMode) {
              debugPrint('MediaHelper: 🔍 [直链解析] 原始提取外部直链: $directUrl');
            }
            final normalized = _normalizeUrl(directUrl);
            if (kDebugMode) {
              debugPrint('MediaHelper: 🔍 [直链解析] 标准化(编码)后直链: $normalized');
            }
            
            // [优化] 连通性预检测与重定向解析：如果是非 Emby 服务器 of the 直链，验证其可达性并追踪最终重定向地址
            // 以防止播放引擎 (ffmpeg) 在跨域重定向时丢失自定义 Request Headers (如 User-Agent) 导致 403
            String finalUrl = normalized;
            bool isReachable = true;
            final authBaseUrl = baseUrl;
            if (authBaseUrl.isNotEmpty && !normalized.contains(Uri.parse(authBaseUrl).host)) {
               debugPrint('MediaHelper: 🔍 正在验证外部直链连通性并解析重定向: $normalized');
               final resolvedUrl = await _resolveRedirect(normalized);
               if (kDebugMode) {
                 debugPrint('MediaHelper: 🔍 [直链解析] 解析重定向后的最终真实地址: $resolvedUrl');
               }
               if (resolvedUrl != null) {
                 finalUrl = resolvedUrl;
                 isReachable = true;
               } else {
                 isReachable = false;
               }
            }

            if (isReachable) {
               debugPrint('MediaHelper: ✅ 命中并通过验证 STRM 直链: $finalUrl');
               setResolvedUrl(item.id, finalUrl, mediaSourceId: mediaSourceId);
               return finalUrl;
            } else {
               debugPrint('MediaHelper: ⚠️ 外部直链校验失败: $normalized');
               // [核心修改] STRM 校验失败时直接抛出异常，不再向下回退
               throw '外部直链连通性校验失败，无法播放。请检查网络连接或该节点是否可用。';
            }
          }

          // 3. 检查是否支持直接播放
          final supportsDirectPlay =
              firstSource['SupportsDirectPlay'] as bool? ?? false;
          final supportsDirectStream =
              firstSource['SupportsDirectStream'] as bool? ?? false;

          if (supportsDirectPlay || supportsDirectStream) {
            debugPrint('MediaHelper: 使用 DirectPlay/DirectStream');
            final url = getPlaybackUrl(
              item.id,
              mediaSourceId: firstSource['Id'] as String?,
            );
            setResolvedUrl(item.id, url, mediaSourceId: mediaSourceId);
            return url;
          }
        }
      }
    } catch (e, stackTrace) {
      // 如果是明确的直链校验失败，直接抛出，不进入回退流程
      if (e is String && e.contains('外部直链')) {
        rethrow;
      }
      
      // [优化] 其他预加载过程中的报错不应干扰主流程，仅在调试模式输出
      if (kDebugMode) {
        debugPrint('MediaHelper: ❌ 直链检测异常 ($e)');
        debugPrint('$stackTrace');
      }
    }

    // 3. 默认回退：使用 Emby 的 Download 接口 (Direct Stream)
    debugPrint('MediaHelper: 使用标准 DirectStream 接口');
    final fallbackUrl = getPlaybackUrl(item.id);
    
    // 缓存解析结果 (有效期 10 分钟)
    _resolvedUrlCache[cacheKey] = (fallbackUrl, DateTime.now().add(const Duration(minutes: 10)));
    return fallbackUrl;
  }

  /// [新增] 手动注入解析好的 URL (用于预加载)
  void setResolvedUrl(String itemId, String url, {String? mediaSourceId}) {
    final cacheKey = mediaSourceId != null ? '${itemId}_$mediaSourceId' : itemId;
    _resolvedUrlCache[cacheKey] = (url, DateTime.now().add(const Duration(minutes: 10)));
  }

  /// [新增] 获取缓存中的 URL
  String? getCachedUrl(String itemId, {String? mediaSourceId}) {
    final cacheKey = mediaSourceId != null ? '${itemId}_$mediaSourceId' : itemId;
    final cached = _resolvedUrlCache[cacheKey];
    if (cached != null && DateTime.now().isBefore(cached.$2)) {
      return cached.$1;
    }
    return null;
  }

  // --- 基础 URL 生成 ---

  /// 生成通用播放/转码 URL
  String getPlaybackUrl(
    String itemId, {
    String? mediaSourceId,
    int? audioStreamIndex,
    int? subtitleStreamIndex,
  }) {
    if (itemId.isEmpty) return '';

    final queryParams = <String, String>{
      'api_key': apiKey,
      'Static': 'true', // [核心修复] 恢复 Static=true，确保 Emby 触发直接流而非转码重定向
      'PlaySessionId': DateTime.now().millisecondsSinceEpoch.toString(),
    };

    if (mediaSourceId != null) queryParams['MediaSourceId'] = mediaSourceId;
    if (audioStreamIndex != null) {
      queryParams['AudioStreamIndex'] = audioStreamIndex.toString();
    }
    if (subtitleStreamIndex != null) {
      queryParams['SubtitleStreamIndex'] = subtitleStreamIndex.toString();
    }

    final uri = Uri.parse(
      '$baseUrl/Videos/$itemId/stream',
    ).replace(queryParameters: queryParams);
    return uri.toString();
  }

  // --- 图像URL生成 ---

  /// [优化] 宽度桶化，提高缓存命中率并减轻服务器负担
  int _getBucketWidth(int width) {
    if (width <= 0) return 400;
    if (width <= 160) return 160;
    if (width <= 320) return 320;
    if (width <= 480) return 480;
    if (width <= 640) return 640;
    if (width <= 960) return 960;
    if (width <= 1280) return 1280;
    return 1920;
  }

  String getImageUrl(
    String itemId, {
    String? tag,
    String type = 'Primary',
    int width = 0,
  }) {
    if (baseUrl.isEmpty) {
      debugPrint('❌ MediaHelper.getImageUrl: BaseURL 为空! 无法生成图片URL');
      return '';
    }

    // 防止生成无效 URL 导致服务器返回 500 错误
    if (tag == null || tag.isEmpty) {
      return '';
    }

    final bucketWidth = _getBucketWidth(width == 0 ? 400 : width);

    final StringBuffer buffer = StringBuffer();
    buffer.write('$baseUrl/Items/$itemId/Images/$type');

    final List<String> params = [];
    params.add('Tag=${Uri.encodeComponent(tag)}');
    params.add('MaxWidth=$bucketWidth');
    params.add('Format=webp'); // [新增] 使用 WebP 格式
    params.add('Quality=80'); // [新增] 默认质量 80
    // params.add('EnableImageEnhancers=false');

    if (params.isNotEmpty) {
      buffer.write('?${params.join('&')}');
    }

    return buffer.toString();
  }

  String getBackdropUrl(
    String itemId, {
    String? tag,
    int width = 0, // [新增] 支持指定宽度
    int quality = 80, // [新增] 支持指定质量
  }) {
    if (baseUrl.isEmpty) {
      debugPrint('❌ MediaHelper.getBackdropUrl: BaseURL 为空!');
      return '';
    }

    final StringBuffer buffer = StringBuffer();
    buffer.write('$baseUrl/Items/$itemId/Images/Backdrop');

    final List<String> params = [];
    if (tag != null) params.add('Tag=${Uri.encodeComponent(tag)}');

    // [优化] 如果未指定宽度，默认限制为 1920，避免加载 4K 原图
    // 如果指定了宽度，则使用桶化宽度
    if (width > 0) {
      params.add('MaxWidth=${_getBucketWidth(width)}');
    } else {
      params.add('MaxWidth=1920');
    }

    params.add('Format=webp'); // [新增] 使用 WebP 格式
    params.add('Quality=$quality'); // [新增] 可配置质量
    // params.add('EnableImageEnhancers=false');

    if (params.isNotEmpty) {
      buffer.write('?${params.join('&')}');
    }

    final url = buffer.toString();
    // debugPrint('✅ MediaHelper.getBackdropUrl: $url');
    return url;
  }

  /// [新增] 背景大图预热逻辑
  Future<void> precacheBackdrop(BuildContext context, String itemId, {String? tag}) async {
    // [优化] 如果没有 tag，说明大概率没有背景图，跳过预热以防止 404 错误
    if (itemId.isEmpty || tag == null || tag.isEmpty) return;
    
    // 生成标准的 1920 宽度预热图
    final url = getBackdropUrl(itemId, tag: tag, width: 1920);
    if (url.isEmpty) return;

    try {
      // [核心修复] 使用 onError 捕获图片加载异常（如 404），防止 GlobalErrorHandler 捕获并报错
      await precacheImage(
        NetworkImage(url, headers: getPlaybackHeaders(url: url)), 
        context,
        onError: (exception, stackTrace) {
          // 静默处理 404 等预热失败，不干扰用户
          if (kDebugMode) {
            debugPrint('⚠️ [Precache] 背景图预加载跳过 (404或网络异常): $itemId');
          }
        },
      );
    } catch (e) {
      if (kDebugMode) {
        debugPrint('⚠️ [Precache] 背景图预热发生异常: $e');
      }
    }
  }

  String getSubtitleUrl(
    String itemId,
    String mediaSourceId,
    int index,
    String codec,
  ) {
    if (baseUrl.isEmpty) return '';

    final StringBuffer buffer = StringBuffer();
    buffer.write('$baseUrl/Items/${Uri.encodeComponent(itemId)}/Subtitles/$index/stream.vtt');
    buffer.write('?MediaSourceId=${Uri.encodeComponent(mediaSourceId)}');
    buffer.write('&codec=${Uri.encodeComponent(codec)}');
    buffer.write('&api_key=$apiKey');

    return buffer.toString();
  }

  Future<String> getBestPlayUrl(
    EmbyItem item, {
    String? mediaSourceId,
    bool forceRefresh = false,
  }) =>
      resolveRemoteUrl(
        item,
        mediaSourceId: mediaSourceId,
        forceRefresh: forceRefresh,
      );

  /// [新增] 获取Emby标准URL，跳过直链检测
  String getEmbyStandardUrl(
    String itemId, {
    String? mediaSourceId,
  }) => getPlaybackUrl(
    itemId,
    mediaSourceId: mediaSourceId,
  );

  String? getRawDirectUrl(EmbyItem item) => null;

  // --- URL连通性检测 ---

  /// [优化] URL可达性验证 - 更严格的验证逻辑
  Future<bool> _isUrlReachable(String url) async {
    if (url.isEmpty || !url.startsWith('http')) return false;

    try {
      // 使用Dio进行更可靠的连接测试 (使用 GET 并请求第一字节以获取真实的 302 重定向和响应)
      final response = await _dio.get<dynamic>(
        url,
        options: Options(
          headers: getPlaybackHeaders(url: url)..addAll({'Range': 'bytes=0-1'}),
          connectTimeout: const Duration(seconds: 5),
          sendTimeout: const Duration(seconds: 5),
          receiveTimeout: const Duration(seconds: 5),
          followRedirects: true,
        ),
      );

      // 接受200, 206(部分内容), 302(重定向)等状态码
      return response.statusCode == 200 ||
          response.statusCode == 206 ||
          response.statusCode == 302;
    } catch (e) {
      debugPrint(
        'MediaHelper: URL可达性验证失败: ${LogService.redactUrl(url, maskHost: true)} - ${LogService.sanitize(e.toString())}',
      );
      return false;
    }
  }

  /// [新增] 解析 HTTP 重定向，获取最终的真实资源 URL
  Future<String?> _resolveRedirect(String url) async {
    if (url.isEmpty || !url.startsWith('http')) return null;

    try {
      // 使用Dio进行更可靠的连接测试 (使用 GET 并请求第一字节以强制触发重定向)
      final response = await _dio.get<dynamic>(
        url,
        options: Options(
          headers: getPlaybackHeaders(url: url)..addAll({'Range': 'bytes=0-1'}),
          connectTimeout: const Duration(seconds: 5),
          sendTimeout: const Duration(seconds: 5),
          receiveTimeout: const Duration(seconds: 5),
          followRedirects: true,
        ),
      );

      if (response.statusCode == 200 ||
          response.statusCode == 206 ||
          response.statusCode == 302) {
        final finalUrl = response.realUri.toString();
        debugPrint(
          'MediaHelper: 成功解析重定向 ${LogService.redactUrl(url, maskHost: true)} -> ${LogService.redactUrl(finalUrl, maskHost: true)}',
        );
        return finalUrl;
      }
    } catch (e) {
      debugPrint(
        'MediaHelper: 重定向解析失败: ${LogService.redactUrl(url, maskHost: true)} - ${LogService.sanitize(e.toString())}',
      );
    }
    return null;
  }

  /// [新增] 快速URL连通性检测
  Future<bool> checkUrlConnectivity(String url) => _isUrlReachable(url);

  // --- 下载管理 ---


  // --- 直链增强功能 ---

  /// [新增] 从媒体源信息中提取多种可能的直链
  String? _extractDirectUrl(Map<String, dynamic> mediaSource) {
    // 1. 检查 Path 字段 (最常见的直链位置)
    final path = mediaSource['Path'] as String?;
    if (path != null && path.trim().isNotEmpty) {
      final trimmedPath = path.trim();
      if (trimmedPath.startsWith('http://') ||
          trimmedPath.startsWith('https://')) {
        return trimmedPath;
      }
    }

    // 2. 检查其他可能的直链字段
    final List<String> possibleUrlFields = [
      'DirectStreamUrl',
      'RemoteUrl',
      'StreamUrl',
      'SourceUrl',
      'MediaUrl',
      'VideoUrl',
      'AudioUrl',
    ];

    for (final field in possibleUrlFields) {
      final url = mediaSource[field] as String?;
      if (url != null && url.trim().isNotEmpty) {
        final trimmedUrl = url.trim();
        if (trimmedUrl.startsWith('http://') ||
            trimmedUrl.startsWith('https://')) {
          debugPrint('MediaHelper: 🔍 在字段 $field 中发现直链: $trimmedUrl');
          return trimmedUrl;
        }
      }
    }

    // 3. 检查特殊协议链接（如magnet、ftp等）
    final specialProtocols = ['magnet:', 'ftp:', 'rtmp:', 'rtsp:'];
    if (path != null && path.trim().isNotEmpty) {
      final trimmedPath = path.trim();
      for (final protocol in specialProtocols) {
        if (trimmedPath.startsWith(protocol)) {
          debugPrint('MediaHelper: 🔍 发现特殊协议直链: $trimmedPath');
          return trimmedPath;
        }
      }
    }

    return null;
  }

  /// [新增] URL标准化处理
  String _normalizeUrl(String url) {
    if (url.isEmpty) return url;
    try {
      // 检查是否已经是合法的 URI
      final uri = Uri.parse(url);
      if (uri.hasScheme) return uri.toString();
      return Uri.encodeFull(url);
    } catch (e) {
      // 如果解析失败（通常是因为包含原始中文字符），执行完全编码
      try {
        return Uri.encodeFull(url);
      } catch (_) {
        return url;
      }
    }
  }

  void dispose() {
    _dio.close();
  }
}
