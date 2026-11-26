import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:xremby/core/di/service_locator.dart';
import 'package:xremby/data/models/server_profile.dart';
import 'package:xremby/features/server/presentation/widgets/server_form.dart';
import 'package:xremby/shared/components/liquid_background.dart';
import 'package:xremby/shared/modules/app_bar/xremby_window_padding.dart';
import 'package:xremby/shared/theme/theme_manager.dart';

/// 添加/编辑服务器页面 (移动端/全屏模式)
class AddServerPage extends StatelessWidget {
  const AddServerPage({super.key, this.editProfile});

  final ServerProfile? editProfile;

  @override
  Widget build(BuildContext context) {
    final themeData = Theme.of(context);
    final theme = locator<ThemeManager>().current;
    final bottomPadding = MediaQuery.paddingOf(context).bottom;

    return Scaffold(
      backgroundColor: themeData.scaffoldBackgroundColor,
      body: Stack(
        children: [
          const Positioned.fill(child: LiquidBackground()),
          CustomScrollView(
            physics: const BouncingScrollPhysics(),
            slivers: [
              // iOS 风格导航栏
              SliverToBoxAdapter(
                child: XrembyWindowPadding(
                  child: Padding(
                    padding: const EdgeInsets.only(left: 4, right: 16, bottom: 8),
                    child: Row(
                      children: [
                        CupertinoButton(
                          padding: EdgeInsets.zero,
                          onPressed: () => Navigator.of(context).pop(),
                          child: Icon(
                            CupertinoIcons.back,
                            color: theme.primary,
                            size: 28,
                          ),
                        ),
                        Text(
                          editProfile != null ? '编辑资源' : '添加资源',
                          style: TextStyle(
                            color: themeData.colorScheme.onSurface,
                            fontSize: 24,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              // Emby 标识 (Hero Section)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(
                          color: const Color(0xFF52B54B).withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF52B54B).withValues(alpha: 0.2),
                              blurRadius: 20,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.play_arrow_rounded,
                          color: Color(0xFF52B54B),
                          size: 36,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Emby Media Server',
                        style: TextStyle(
                          color: themeData.colorScheme.onSurface,
                          fontSize: 26,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.5,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '输入您的服务器详情以开始连接',
                        style: TextStyle(
                          color: themeData.colorScheme.onSurface.withValues(alpha: 0.4),
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // 表单区域
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: ServerForm(
                    editProfile: editProfile,
                    onSuccess: () => Navigator.of(context).pop(),
                  ),
                ),
              ),

              SliverToBoxAdapter(
                child: SizedBox(height: bottomPadding + 32),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
