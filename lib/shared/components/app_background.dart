import 'package:flutter/material.dart';
import 'package:xremby/core/di/service_locator.dart';
import 'package:xremby/shared/theme/theme_manager.dart';
import 'package:xremby/ui/mobile/core/mobile_background.dart';

/// 全局通用的背景组件 (App Background)
///
/// 提供一致的背景图展示，并内置 RepaintBoundary 以隔离底层图形重绘。
class AppBackground extends StatelessWidget {
  const AppBackground({super.key});

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: locator<ThemeManager>(),
        builder: (context, _) {
          final theme = locator<ThemeManager>().current;
          final bgImage = theme.backgroundImage;

          return RepaintBoundary(
            child: SizedBox.expand(
              child: Stack(
                children: [
                  // 基础背景色
                  Positioned.fill(
                    child: ColoredBox(color: theme.background),
                  ),
                  
                  // 如果是图片背景则显示图片
                  if (bgImage != null)
                    Positioned.fill(
                      child: Image.asset(
                        bgImage,
                        fit: BoxFit.cover,
                        cacheWidth: 1024,
                      ),
                    ),

                  // 如果是移动端且没有背景图，则增加动态色块（Liquid Glass 核心效果）
                  // 这样能确保二级页面与主页面的背景完全统一
                  if (bgImage == null)
                    const Positioned.fill(
                      child: MobileBackground(),
                    ),
                ],
              ),
            ),
          );
        },
      );
}
