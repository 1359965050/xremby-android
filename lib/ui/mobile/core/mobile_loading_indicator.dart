import 'package:flutter/cupertino.dart';
import 'package:xremby/core/di/service_locator.dart';
import 'package:xremby/shared/theme/theme_manager.dart';

/// 移动端专属加载指示器 (Android 优化)
/// 
/// 严格遵循 8px 间距与 iOS 系统质感。
class MobileLoadingIndicator extends StatelessWidget {
  const MobileLoadingIndicator({
    super.key,
    this.message,
    this.radius = 15,
  });

  final String? message;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final theme = locator<ThemeManager>().current;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CupertinoActivityIndicator(radius: radius, color: theme.onSurface.withValues(alpha: 0.7)),
          if (message != null) ...[
            const SizedBox(height: 12),
            Text(
              message!,
              style: TextStyle(
                color: theme.onSurfaceVariant.withValues(alpha: 0.5),
                fontSize: 14,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
