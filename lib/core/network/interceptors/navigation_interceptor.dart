import 'package:dio/dio.dart';
import 'package:xremby/shared/utils/logger.dart';

/// 导航避让拦截器
/// 
/// 已移除 Level 7/3+ 转场避让逻辑，恢复初始同步请求模式。
class NavigationInterceptor extends Interceptor {
  NavigationInterceptor({required this.logger});
  
  final LogService logger;

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    handler.next(options);
  }

  @override
  void onResponse(Response<dynamic> response, ResponseInterceptorHandler handler) {
    handler.next(response);
  }
}
