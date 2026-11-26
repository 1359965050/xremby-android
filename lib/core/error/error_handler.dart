import 'dart:async';
import 'dart:io';
import 'package:dio/dio.dart';
import 'package:xremby/core/error/exceptions.dart';

/// 用户友好的错误消息转换器
///
/// 将各种异常转换为易于理解的中文提示
class UserFriendlyError {
  /// 获取友好的错误消息
  static String getMessage(dynamic error) {
    if (error == null) return '未知错误';

    // 0. 处理字符串类型的错误
    if (error is String) {
      if (error.contains(': 404')) return '请求的资源不存在 (404)';
      if (error.contains(': 401')) return '登录已过期，请重新登录 (401)';
      if (error.contains(': 500')) return '服务器内部错误 (500)';
      if (error.contains(': 502')) return '网关错误 (502)';
      if (error.contains(': 503')) return '服务暂时不可用 (503)';
      if (error.contains('Timeout')) return '请求超时，请稍后重试';
      if (error.contains('SocketException')) return '网络连接失败';
      if (error.contains('DioException')) {
        // 如果是 DioException 的字符串形式，尝试提取关键信息
        if (error.contains('status code of 404')) return '请求的资源不存在 (404)';
        if (error.contains('status code of 401')) return '登录已过期 (401)';
        if (error.contains('status code of 500')) return '服务器错误 (500)';
        return '网络请求失败';
      }
      return error;
    }

    // 1. 自定义异常
    if (error is AppException) {
      return _getAppExceptionMessage(error);
    }

    // 2. 网络相关异常
    if (error is SocketException) {
      return '网络连接失败，请检查网络设置';
    }

    if (error is TimeoutException) {
      return '请求超时，请稍后重试';
    }

    // 3. Dio 异常
    if (error is DioException) {
      return _getDioExceptionMessage(error);
    }

    // 4. 处理 Exception 类型
    if (error is FormatException) {
      return '数据格式错误，请稍后重试';
    }

    if (error is Exception) {
      final msg = error.toString();
      if (msg.contains(': 404')) return '请求的资源不存在 (404)';
      if (msg.contains(': 401')) return '登录已过期 (401)';
      if (msg.contains(': 500')) return '服务器错误 (500)';
      
      // 更鲁棒的移除 'Exception: ' 或 'FormatException: ' 前缀
      return msg.replaceFirst(RegExp(r'^.*?Exception: '), '');
    }

    // 7. 其他异常
    return '发生错误：${error.toString()}';
  }

  /// 获取应用自定义异常消息
  static String _getAppExceptionMessage(AppException error) {
    if (error is AuthException) {
      return '认证失败：${error.message}';
    }
    
    if (error is ServerException) {
      return '服务器错误 (${error.statusCode}): ${error.message}';
    }

    if (error is NetworkException) {
      return error.message;
    }

    if (error is ParseException) {
      return '数据解析失败：${error.message}';
    }

    return error.message;
  }

  /// 获取 Dio 异常消息
  static String _getDioExceptionMessage(DioException error) {
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
        return '连接超时，请检查网络';

      case DioExceptionType.sendTimeout:
        return '发送数据超时，请重试';

      case DioExceptionType.receiveTimeout:
        return '接收数据超时，请重试';

      case DioExceptionType.badResponse:
        final statusCode = error.response?.statusCode;
        return _getHttpStatusMessage(statusCode);

      case DioExceptionType.cancel:
        return '请求已取消';

      case DioExceptionType.connectionError:
        return '网络连接失败，请检查网络设置';

      case DioExceptionType.badCertificate:
        return '证书验证失败';

      case DioExceptionType.unknown:
        return '网络请求失败，请稍后重试';
      case DioExceptionType.transformTimeout:
        return '数据转换超时';
    }
  }

  /// 获取 HTTP 状态码消息
  static String _getHttpStatusMessage(int? statusCode) {
    if (statusCode == null) {
      return '服务器无响应';
    }

    switch (statusCode) {
      case 400:
        return '请求参数错误';
      case 401:
        return '未授权，请重新登录';
      case 403:
        return '没有访问权限';
      case 404:
        return '请求的资源不存在';
      case 408:
        return '请求超时';
      case 429:
        return '请求过于频繁，请稍后再试';
      case 500:
        return '服务器内部错误';
      case 502:
        return '网关错误';
      case 503:
        return '服务暂时不可用';
      case 504:
        return '网关超时';
      default:
        if (statusCode >= 400 && statusCode < 500) {
          return '客户端错误 ($statusCode)';
        } else if (statusCode >= 500) {
          return '服务器错误 ($statusCode)';
        }
        return '请求失败 ($statusCode)';
    }
  }

  /// 获取错误的详细信息（用于调试）
  static String getDetailedMessage(dynamic error, {StackTrace? stackTrace}) {
    final buffer = StringBuffer();

    // 基本错误信息
    buffer.writeln('错误类型: ${error.runtimeType}');
    buffer.writeln('错误消息: ${getMessage(error)}');

    // 详细信息
    if (error is AppException) {
      if (error.details != null) {
        buffer.writeln('详细信息: ${error.details}');
      }
    }

    if (error is DioException) {
      buffer.writeln('请求路径: ${error.requestOptions.path}');
      if (error.response != null) {
        buffer.writeln('响应数据: ${error.response?.data}');
      }
    }

    // 堆栈跟踪
    if (stackTrace != null) {
      buffer.writeln('\n堆栈跟踪:');
      buffer.writeln(stackTrace.toString());
    }

    return buffer.toString();
  }
}
