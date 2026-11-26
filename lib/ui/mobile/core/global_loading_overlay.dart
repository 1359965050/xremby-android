import 'package:flutter/material.dart';
import 'package:xremby/core/di/service_locator.dart';
import 'package:xremby/core/services/loading_service.dart';
import 'package:xremby/ui/mobile/core/mobile_loading_indicator.dart';

/// [性能优化] 全局加载遮罩层
/// 
/// 监听 [LoadingService] 的状态，提供非阻塞 (Linear) 与阻塞 (Modal) 的加载反馈。
class GlobalLoadingOverlay extends StatelessWidget {
  const GlobalLoadingOverlay({super.key, required this.child});
  
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final loading = locator<LoadingService>();
    final theme = Theme.of(context);
    
    return Stack(
      children: [
        child,
        
        // 1. 顶部线性进度条 (LoadingLevel.linear)
        ValueListenableBuilder<LoadingLevel>(
          valueListenable: loading.level,
          builder: (context, level, _) {
            if (level != LoadingLevel.linear) return const SizedBox.shrink();
            
            return Positioned(
              top: MediaQuery.of(context).padding.top, // 避开状态栏
              left: 0,
              right: 0,
              child: SizedBox(
                height: 2,
                child: LinearProgressIndicator(
                  minHeight: 2,
                  backgroundColor: Colors.transparent,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    theme.colorScheme.primary.withValues(alpha: 0.8),
                  ),
                ),
              ),
            );
          },
        ),
        
        // 2. 居中模态遮罩 (LoadingLevel.modal)
        ValueListenableBuilder<LoadingLevel>(
          valueListenable: loading.level,
          builder: (context, level, _) {
            if (level != LoadingLevel.modal) return const SizedBox.shrink();
            
            return Container(
              width: double.infinity,
              height: double.infinity,
              color: theme.scaffoldBackgroundColor.withValues(alpha: 0.3),
              child: ValueListenableBuilder<String?>(
                valueListenable: loading.message,
                builder: (context, msg, _) => MobileLoadingIndicator(message: msg),
              ),
            );
          },
        ),
      ],
    );
  }
}
