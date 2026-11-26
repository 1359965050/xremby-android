/// 应用程序自定义异常基类
class AppException implements Exception {

  AppException(this.message, {this.details, this.error});
  final String message;
  final String? details;
  final dynamic error;

  @override
  String toString() => '$runtimeType: $message${details != null ? '\nDetails: $details' : ''}';
}

/// 参数异常
class ArgumentException extends AppException {
  ArgumentException(super.message, {super.details, super.error});
}

/// 网络异常
class NetworkException extends AppException {

  NetworkException(super.message, {super.details, super.error, this.statusCode});

  factory NetworkException.fromStatusCode(int statusCode, {String? message}) {
    switch (statusCode) {
      case 401:
        return AuthException(message ?? '未授权访问', statusCode: statusCode);
      case 403:
        return PermissionException(message ?? '权限不足', statusCode: statusCode);
      case 404:
        return NotFoundException(message ?? '请求的资源不存在', statusCode: statusCode);
      case 500:
        return ServerException(message ?? '服务器内部错误', statusCode: statusCode);
      default:
        return NetworkException(
          message ?? '网络请求失败',
          statusCode: statusCode,
          details: 'HTTP状态码: $statusCode',
        );
    }
  }
  final int? statusCode;
}

/// 认证异常
class AuthException extends NetworkException {
  AuthException(super.message, {super.details, super.error, super.statusCode});
}

/// 权限异常
class PermissionException extends NetworkException {
  PermissionException(super.message, {super.details, super.error, super.statusCode});
}

/// 资源未找到异常
class NotFoundException extends NetworkException {
  NotFoundException(super.message, {super.details, super.error, super.statusCode});
}

/// 服务器异常
class ServerException extends NetworkException {
  ServerException(super.message, {super.details, super.error, super.statusCode});
}

/// 本地存储异常
class StorageException extends AppException {
  StorageException(super.message, {super.details, super.error});
}

/// 数据解析异常
class ParseException extends AppException {
  ParseException(super.message, {super.details, super.error});
}

/// 业务逻辑异常
class BusinessException extends AppException {

  BusinessException(super.message, {this.code = '', super.details, super.error});
  final String code;

  @override
  String toString() => '$runtimeType${code.isNotEmpty ? '($code)' : ''}: $message${details != null ? '\nDetails: $details' : ''}';
}
