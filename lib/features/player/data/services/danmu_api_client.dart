import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:xremby/core/di/service_locator.dart';
import 'package:xremby/shared/utils/logger.dart';

/// 专门用于弹幕 API 的 Dio 客户端
/// 支持自动 Gzip 解压和统一的日志记录
class DanmuApiClient {
  DanmuApiClient({required String baseUrl}) {
    _dio = Dio(
      BaseOptions(
        baseUrl: baseUrl,
        connectTimeout: const Duration(seconds: 60),
        receiveTimeout: const Duration(seconds: 120),
        sendTimeout: const Duration(seconds: 60),
        headers: {
          'Accept': 'application/json',
          'Accept-Encoding': 'gzip',
          'User-Agent': 'xremby/1.1.0',
        },
        // Dio 默认会自动处理 Accept-Encoding: gzip 并解压
        validateStatus: (status) => status != null && status < 600,
      ),
    );

    _setupInterceptors();
  }

  late final Dio _dio;
  Dio get dio => _dio;

  void _setupInterceptors() {
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          if (kDebugMode) {
            locator<LogService>().d(
              'DANMU REQ: ${options.method} ${options.uri}',
              tag: 'DanmuApi',
            );
          }
          handler.next(options);
        },
        onResponse: (response, handler) {
          if (kDebugMode) {
            final encoding = response.headers.value('content-encoding');
            final contentType = response.headers.value('content-type');
            final dataType = response.data.runtimeType;
            locator<LogService>().d(
              'DANMU RES: ${response.statusCode} (Encoding: $encoding, Type: $contentType, Data: $dataType) ${response.requestOptions.uri}',
              tag: 'DanmuApi',
            );
          }
          handler.next(response);
        },
        onError: (err, handler) {
          locator<LogService>().e(
            'DANMU ERR: ${err.type} - ${err.requestOptions.uri}',
            error: err.message,
            tag: 'DanmuApi',
          );
          handler.next(err);
        },
      ),
    );
  }

  /// 更新 API 地址
  void updateBaseUrl(String baseUrl) {
    if (baseUrl.isEmpty) return;
    _dio.options.baseUrl = baseUrl.endsWith('/')
        ? baseUrl.substring(0, baseUrl.length - 1)
        : baseUrl;
  }
}
