import 'dart:async';
import 'dart:io';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:xremby/core/di/service_locator.dart';
import 'package:xremby/data/models/server_profile.dart';
import 'package:xremby/data/services/server_manager.dart';
import 'package:xremby/features/server/presentation/pages/add_server_page.dart';
import 'package:xremby/features/server/presentation/widgets/server_card.dart';
import 'package:xremby/shared/components/liquid_glass.dart';
import 'package:xremby/shared/modules/app_bar/xremby_window_padding.dart';
import 'package:xremby/shared/theme/app_theme.dart';
import 'package:xremby/shared/theme/theme_manager.dart';

/// 服务器列表页面
///
/// 第 4 个 Tab，展示所有已添加的 Emby 服务器。
/// 支持添加、切换、编辑、删除操作。
class ServerListPage extends StatefulWidget {
  const ServerListPage({super.key});

  @override
  State<ServerListPage> createState() => _ServerListPageState();
}

class _ServerListPageState extends State<ServerListPage> {
  late final ServerManager _serverManager;
  final Map<String, int?> _pingResults = {};
  bool _isPinging = false;
  bool _isGridView = true; // 默认网格视图

  @override
  void initState() {
    super.initState();
    _serverManager = locator<ServerManager>();
    _serverManager.addListener(_onServerChanged);
    
    _loadViewPreference();

    // 首次加载时检测延迟
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _pingAllServers();
    });
  }

  final GlobalKey _menuKey = GlobalKey();

  Future<void> _loadViewPreference() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _isGridView = prefs.getBool('isServerGridView') ?? true;
    });
  }

  Future<void> _toggleViewStyle(bool isGrid) async {
    if (_isGridView == isGrid) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('isServerGridView', isGrid);
    if (!mounted) return;
    setState(() {
      _isGridView = isGrid;
    });
  }

  void _showViewStyleMenu() {
    HapticFeedback.lightImpact();
    final theme = locator<ThemeManager>().current;
    
    // 获取按钮位置用于定位悬浮卡片
    final RenderBox? renderBox = _menuKey.currentContext?.findRenderObject() as RenderBox?;
    if (renderBox == null) return;
    
    final offset = renderBox.localToGlobal(Offset.zero);
    final Size screenSize = MediaQuery.sizeOf(context);
    
    showMenu<bool>(
      context: context,
      useRootNavigator: true,
      // 这里的 position 是相对于屏幕四个边缘的距离 (L, T, R, B)
      position: RelativeRect.fromLTRB(
        offset.dx + renderBox.size.width - 180, // 左边距：按钮右边缘减去卡片预估宽度(180)
        offset.dy + renderBox.size.height + 8,  // 上边距：按钮底部加偏移量
        screenSize.width - (offset.dx + renderBox.size.width), // 右边距：屏幕宽度减去按钮右边缘
        0, // 下边距忽略
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      color: theme.surface.withValues(alpha: 0.95), // 保持液态感
      elevation: 8,
      items: [
        // 标题项（禁用点击）
        PopupMenuItem<bool>(
          enabled: false,
          height: 32,
          child: Text(
            '展示样式',
            style: TextStyle(
              color: theme.onSurfaceVariant.withValues(alpha: 0.5),
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        const PopupMenuDivider(height: 1),
        PopupMenuItem<bool>(
          onTap: () => _toggleViewStyle(true),
          child: Row(
            children: [
              Icon(Icons.grid_view_rounded, size: 18, color: theme.onSurface),
              const SizedBox(width: 12),
              Expanded(
                child: Text('网格视图', style: TextStyle(color: theme.onSurface, fontSize: 14)),
              ),
              if (_isGridView) Icon(Icons.check, color: theme.primary, size: 18),
            ],
          ),
        ),
        PopupMenuItem<bool>(
          onTap: () => _toggleViewStyle(false),
          child: Row(
            children: [
              Icon(Icons.view_list_rounded, size: 18, color: theme.onSurface),
              const SizedBox(width: 12),
              Expanded(
                child: Text('列表视图', style: TextStyle(color: theme.onSurface, fontSize: 14)),
              ),
              if (!_isGridView) Icon(Icons.check, color: theme.primary, size: 18),
            ],
          ),
        ),
      ],
    );
  }

  @override
  void dispose() {
    _serverManager.removeListener(_onServerChanged);
    super.dispose();
  }

  void _onServerChanged() {
    if (!mounted) return;
    setState(() {});
  }

  /// 检测所有服务器延迟
  Future<void> _pingAllServers() async {
    if (_isPinging) return;
    HapticFeedback.lightImpact();
    setState(() => _isPinging = true);

    // 使用 .toList() 饥饿计算，确保所有的 future 在此瞬间并行激发（避免 iterable 懒加载延迟）
    final pingFutures = _serverManager.servers.map((server) async {
      final ms = await _pingServer(server);
      if (mounted) {
        setState(() => _pingResults[server.id] = ms);
      }
    }).toList();

    // 等待所有探测都完成
    await Future.wait(pingFutures);

    // 2. 刷新各服务器媒体库统计 (带冷却保护)
    // 注意：此处不传 force: true，仅在手动点击刷新时可能需要强制。
    // 但根据 _pingAllServers 的调用位置，手动点击时可以设为 force: true
    await _serverManager.refreshAllServerStats(force: true);

    if (!mounted) return;
    setState(() => _isPinging = false);
  }

  Future<int?> _pingServer(ServerProfile profile) async {
    try {
      final uri = Uri.parse(profile.baseUrl);
      // 提供后备解析防止非常规地址报错
      final host = uri.host.isNotEmpty ? uri.host : profile.baseUrl;
      final port = uri.hasPort ? uri.port : (uri.scheme == 'https' ? 443 : 80);

      final stopwatch = Stopwatch()..start();
      final socket = await Socket.connect(
        host,
        port,
        // 第一次冷启动（网卡唤醒、DNS首次解析）在部分设备上可能会超过 2s，修改回较为稳定的 4s
        timeout: const Duration(seconds: 4), 
      );
      stopwatch.stop();
      socket.destroy();
      return stopwatch.elapsedMilliseconds;
    } catch (_) {
      return null;
    }
  }

  void _navigateToAddServer() {
    HapticFeedback.mediumImpact();
    Navigator.of(context).push(
      CupertinoPageRoute<void>(
        builder: (_) => const AddServerPage(),
      ),
    );
  }

  void _navigateToEditServer(ServerProfile profile) {
    HapticFeedback.mediumImpact();
    Navigator.of(context).push(
      CupertinoPageRoute<void>(
        builder: (_) => AddServerPage(editProfile: profile),
      ),
    );
  }

  Future<void> _handleSwitchServer(ServerProfile profile) async {
    if (_serverManager.activeServer?.id == profile.id) return;
    HapticFeedback.mediumImpact();
    await _serverManager.switchServer(profile.id);
  }

  Future<void> _handleDeleteServer(ServerProfile profile) async {
    HapticFeedback.heavyImpact();
    await _serverManager.removeServer(profile.id);
  }

  Future<void> _handleRemarkServer(ServerProfile profile, String remark) async {
    HapticFeedback.mediumImpact();
    final updated = profile.copyWith(remark: remark);
    await _serverManager.updateServer(updated);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: locator<ThemeManager>(),
        builder: (context, _) {
          final theme = locator<ThemeManager>().current;
          final servers = _serverManager.servers;

          return Scaffold(
            backgroundColor: Colors.transparent,
            body: CustomScrollView(
              physics: servers.isEmpty
                  ? const NeverScrollableScrollPhysics()
                  : const BouncingScrollPhysics(),
              slivers: [
                // 标题栏 - 仅在有服务器时显示
                if (servers.isNotEmpty)
                  SliverToBoxAdapter(
                    child: XrembyWindowPadding(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                        child: Row(
                          children: [
                            Text(
                              '媒体服务器',
                              style: TextStyle(
                                color: theme.onSurface,
                                fontSize: 28,
                                fontWeight: FontWeight.w700,
                                letterSpacing: -0.5,
                              ),
                            ),
                            const Spacer(),
                            
                            // 刷新按钮
                            _HeaderButton(
                              icon: _isPinging
                                  ? CupertinoIcons.arrow_2_circlepath
                                  : CupertinoIcons.arrow_clockwise,
                              onTap: _isPinging ? null : _pingAllServers,
                              isLoading: _isPinging,
                              theme: theme,
                            ),
                            const SizedBox(width: 8),

                            // 添加按钮
                            _HeaderButton(
                              icon: CupertinoIcons.plus,
                              onTap: _navigateToAddServer,
                              theme: theme,
                            ),
                            const SizedBox(width: 8),

                            // 视图切换按钮
                            _HeaderButton(
                              key: _menuKey,
                              icon: CupertinoIcons.ellipsis,
                              onTap: _showViewStyleMenu,
                              theme: theme,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                // 服务器列表或空状态
                if (servers.isEmpty)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: _EmptyState(onAdd: _navigateToAddServer, theme: theme),
                  )
                else if (_isGridView)
                  SliverPadding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    sliver: SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (context, index) {
                          final startIndex = index * 2;
                          final isLastRow = startIndex + 2 >= servers.length;

                          return Padding(
                            padding: EdgeInsets.only(bottom: isLastRow ? 0 : 12),
                            child: IntrinsicHeight(
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  // 第一张卡片
                                  Expanded(
                                    child: ServerCard(
                                      profile: servers[startIndex],
                                      isActive: _serverManager.activeServer?.id ==
                                          servers[startIndex].id,
                                      pingMs: _pingResults[servers[startIndex].id],
                                      isGridView: true,
                                      onTap: () =>
                                          _handleSwitchServer(servers[startIndex]),
                                      onEdit: () =>
                                          _navigateToEditServer(servers[startIndex]),
                                      onDelete: () =>
                                          _handleDeleteServer(servers[startIndex]),
                                      onRemark: (val) => _handleRemarkServer(
                                          servers[startIndex], val),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  // 第二张卡片 (如果有)
                                  Expanded(
                                    child: startIndex + 1 < servers.length
                                        ? ServerCard(
                                            profile: servers[startIndex + 1],
                                            isActive:
                                                _serverManager.activeServer?.id ==
                                                    servers[startIndex + 1].id,
                                            pingMs: _pingResults[
                                                servers[startIndex + 1].id],
                                            isGridView: true,
                                            onTap: () => _handleSwitchServer(
                                                servers[startIndex + 1]),
                                            onEdit: () => _navigateToEditServer(
                                                servers[startIndex + 1]),
                                            onDelete: () => _handleDeleteServer(
                                                servers[startIndex + 1]),
                                            onRemark: (val) => _handleRemarkServer(
                                                servers[startIndex + 1], val),
                                          )
                                        : const SizedBox.shrink(),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                        childCount: (servers.length / 2).ceil(),
                      ),
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    sliver: SliverList.separated(
                      itemCount: servers.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        final server = servers[index];
                        return ServerCard(
                          profile: server,
                          isActive: _serverManager.activeServer?.id == server.id,
                          pingMs: _pingResults[server.id],
                          onTap: () => _handleSwitchServer(server),
                          onEdit: () => _navigateToEditServer(server),
                          onDelete: () => _handleDeleteServer(server),
                          onRemark: (val) => _handleRemarkServer(server, val),
                        );
                      },
                    ),
                  ),

                const SliverToBoxAdapter(child: SizedBox(height: 120)),
              ],
            ),
          );
        },
      );
}

// ───── 辅助组件 ─────

class _HeaderButton extends StatelessWidget {
  const _HeaderButton({
    super.key,
    required this.icon,
    required this.onTap,
    required this.theme,
    this.isLoading = false,
  });

  final IconData icon;
  final VoidCallback? onTap;
  final AppTheme theme;
  final bool isLoading;

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: theme.onSurface.withValues(alpha: 0.05),
            shape: BoxShape.circle,
          ),
          child: isLoading
              ? const Padding(
                  padding: EdgeInsets.all(10),
                  child: CupertinoActivityIndicator(radius: 8),
                )
              : Icon(
                  icon,
                  size: 22,
                  color: theme.onSurface.withValues(alpha: 0.8),
                ),
        ),
      );
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.onAdd, required this.theme});

  final VoidCallback onAdd;
  final AppTheme theme;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 40),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // 带有发光效果的图标容器
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: theme.primary.withValues(alpha: 0.1),
                  boxShadow: [
                    BoxShadow(
                      color: theme.primary.withValues(alpha: 0.15),
                      blurRadius: 40,
                      spreadRadius: 4,
                    ),
                  ],
                ),
                child: Icon(
                  CupertinoIcons.square_stack_3d_up,
                  size: 64,
                  color: theme.primary,
                ),
              ),
              const SizedBox(height: 32),
              Text(
                '欢迎使用 Xremby',
                style: TextStyle(
                  color: theme.onSurface,
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                '开启您的沉浸式媒体之旅\n请先添加一个 Emby 服务器',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: theme.onSurface.withValues(alpha: 0.5),
                  fontSize: 15,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 40),

              // 现代化按钮
              GestureDetector(
                onTap: onAdd,
                child: LiquidGlassContainer(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 32, vertical: 14),
                  borderRadius: BorderRadius.circular(16),
                  backgroundColor: theme.primary.withValues(alpha: 0.1),
                  borderColor: theme.primary.withValues(alpha: 0.3),
                  blurSigma: 10,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(CupertinoIcons.plus, size: 20, color: theme.primary),
                      const SizedBox(width: 8),
                      Text(
                        '添加媒体服务器',
                        style: TextStyle(
                          color: theme.primary,
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      );
}
