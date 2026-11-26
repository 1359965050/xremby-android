import 'package:animations/animations.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:xremby/core/di/service_locator.dart';
import 'package:xremby/data/models/emby_item.dart';
import 'package:xremby/data/services/media_helper.dart';
import 'package:xremby/features/details/presentation/pages/item_detail_page.dart';

class AppRouter {
  static final GlobalKey<NavigatorState> navigatorKey =
      GlobalKey<NavigatorState>();
  // 1. 基础跳转 (Push) — iOS 风格右侧滑入 + 旧页面视差降暗
  static Future<T?> push<T>(
    BuildContext context,
    Widget page, {
    bool fade = false,
  }) {
    // [优化] 如果是详情页，触发图片预热以消除转场闪烁
    if (page is ItemDetailPage) {
      precacheItemImage(context, page.item);
    }

    return Navigator.of(context).push<T>(
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) => page,
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          if (fade) {
            return FadeTransition(opacity: animation, child: child);
          }
          // [优化] iOS 风格滑入转场 + 旧页面轻微缩小降暗（视差感）
          final curvedAnimation = CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
            reverseCurve: Curves.easeInCubic,
          );
          return SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(1.0, 0.0),
              end: Offset.zero,
            ).animate(curvedAnimation),
            child: child,
          );
        },
        reverseTransitionDuration: const Duration(milliseconds: 280),
      ),
    );
  }

  /// 预热图片纹理
  static void precacheItemImage(BuildContext context, EmbyItem item) {
    final String? tag = item.backdropImageTag ?? item.primaryImageTag;
    if (tag == null) return;

    final String type = item.backdropImageTag != null ? 'Backdrop' : 'Primary';
    final mediaHelper = locator<MediaHelper>();
    final imageUrl = mediaHelper.getImageUrl(item.id, tag: tag, type: type, width: 1000);
    
    if (imageUrl.isNotEmpty) {
      // [修复] 增加 onError 捕获图片加载异常，防止触发 GlobalErrorHandler
      precacheImage(
        NetworkImage(imageUrl), 
        context,
        onError: (e, s) {
          if (kDebugMode) {
            debugPrint('⚠️ [RouterPrecache] 预加载失败 (静默跳过): $e');
          }
        },
      );
    }
  }

  // 1.5. 高阶硬件加速动画 (Shared Axis Scale) - 用于设置、搜索等二级页面的华丽物理切入
  static Future<T?> pushSharedAxis<T>(
    BuildContext context,
    Widget page,
  ) => Navigator.of(context).push<T>(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 400),
        reverseTransitionDuration: const Duration(milliseconds: 350),
        pageBuilder: (context, animation, secondaryAnimation) {
          // 核心！利用生命周期阻断底层的海量毛玻璃模糊（保住掉帧点）
          animation.addStatusListener((status) {
            if (status == AnimationStatus.forward || status == AnimationStatus.reverse) {
              locator.performance.isTransitioning.value = true;
            } else if (status == AnimationStatus.completed || status == AnimationStatus.dismissed) {
              locator.performance.isTransitioning.value = false;
            }
          });

          return page;
        },
        transitionsBuilder: (context, animation, secondaryAnimation, child) =>
          SharedAxisTransition(
            animation: animation,
            secondaryAnimation: secondaryAnimation,
            transitionType: SharedAxisTransitionType.scaled,
            // 关闭填充色防止透出黑边
            fillColor: Colors.transparent,
            child: child,
          ),
      ),
    );

  /// 播放器专用弹窗 - 解决黄线问题并提供一致的物理缩放动画
  static Future<T?> showPlayerDialog<T>({
    required BuildContext context,
    required Widget child,
    String? barrierLabel,
    bool barrierDismissible = true,
  }) =>
      showGeneralDialog<T>(
        context: context,
        barrierDismissible: barrierDismissible,
        barrierLabel: barrierLabel ?? 'PlayerDialog',
        barrierColor: Colors.black54,
        transitionDuration: const Duration(milliseconds: 300),
        pageBuilder: (context, animation, secondaryAnimation) => Material(
          color: Colors.transparent,
          child: Stack(
            children: [
              if (barrierDismissible)
                GestureDetector(
                  onTap: () => Navigator.of(context).pop(),
                  behavior: HitTestBehavior.opaque,
                  child: const SizedBox.expand(),
                ),
              Center(child: child),
            ],
          ),
        ),
        transitionBuilder: (context, animation, secondaryAnimation, child) =>
            FadeTransition(
          opacity: animation,
          child: child,
        ),
      );

  // 2. 替换当前页面 (Replacement) - 用于登录成功后
  static Future<T?> pushReplacement<T, TO>(BuildContext context, Widget page) =>
      Navigator.of(context).pushReplacement(
        PageRouteBuilder(
          pageBuilder: (context, animation, secondaryAnimation) => page,
          transitionsBuilder: (context, animation, secondaryAnimation, child) =>
              FadeTransition(opacity: animation, child: child),
        ),
      );

  // 3. 清空栈并跳转 (RemoveUntil) - 用于注销
  static Future<T?> pushAndRemoveUntil<T>(BuildContext context, Widget page) =>
      Navigator.of(context).pushAndRemoveUntil(
        PageRouteBuilder(
          pageBuilder: (context, animation, secondaryAnimation) => page,
          transitionsBuilder: (context, animation, secondaryAnimation, child) =>
              FadeTransition(opacity: animation, child: child),
        ),
        (route) => false,
      );
}
