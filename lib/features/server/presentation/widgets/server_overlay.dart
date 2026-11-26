import 'dart:async';
import 'dart:io';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:xremby/core/di/service_locator.dart';
import 'package:xremby/data/models/server_profile.dart';
import 'package:xremby/data/services/server_manager.dart';
import 'package:xremby/features/player/presentation/mobile/widgets/components/mobile_ios_blur_container.dart';
import 'package:xremby/features/server/presentation/widgets/server_card.dart';
import 'package:xremby/features/server/presentation/widgets/server_form.dart';
import 'package:xremby/shared/theme/app_theme.dart';
import 'package:xremby/shared/theme/theme_manager.dart';

/// 桌面端专用的服务器管理悬浮窗
class ServerOverlay extends StatefulWidget {
  const ServerOverlay({super.key, required this.onClose});

  final VoidCallback onClose;

  @override
  State<ServerOverlay> createState() => _ServerOverlayState();
}

enum _ServerView { list, form }

class _ServerOverlayState extends State<ServerOverlay> with SingleTickerProviderStateMixin {
  late final ServerManager _serverManager;
  final Map<String, int?> _pingResults = {};
  bool _isPinging = false;
  
  _ServerView _currentView = _ServerView.list;
  ServerProfile? _editingProfile;
  
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _serverManager = locator<ServerManager>();
    _serverManager.addListener(_onServerChanged);
    
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 350),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _animationController, 
      curve: Curves.easeOutCubic,
    );
    _scaleAnimation = Tween<double>(begin: 0.95, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeOutBack),
    );

    _animationController.forward();
    
    // 自动触发一次延迟检测
    WidgetsBinding.instance.addPostFrameCallback((_) => _pingAllServers());
  }

  @override
  void dispose() {
    _serverManager.removeListener(_onServerChanged);
    _animationController.dispose();
    super.dispose();
  }

  void _onServerChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _pingAllServers() async {
    if (_isPinging) return;
    if (mounted) setState(() => _isPinging = true);

    final pingFutures = _serverManager.servers.map((server) async {
      final ms = await _pingServer(server);
      if (mounted) {
        setState(() => _pingResults[server.id] = ms);
      }
    }).toList();

    await Future.wait(pingFutures);
    await _serverManager.refreshAllServerStats(force: true);

    if (mounted) setState(() => _isPinging = false);
  }

  Future<int?> _pingServer(ServerProfile profile) async {
    try {
      final uri = Uri.parse(profile.baseUrl);
      final host = uri.host.isNotEmpty ? uri.host : profile.baseUrl;
      final port = uri.hasPort ? uri.port : (uri.scheme == 'https' ? 443 : 80);

      final stopwatch = Stopwatch()..start();
      final socket = await Socket.connect(
        host,
        port,
        timeout: const Duration(seconds: 3),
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
    setState(() {
      _editingProfile = null;
      _currentView = _ServerView.form;
    });
  }

  void _navigateToEditServer(ServerProfile profile) {
    HapticFeedback.mediumImpact();
    setState(() {
      _editingProfile = profile;
      _currentView = _ServerView.form;
    });
  }

  Future<void> _handleSwitchServer(ServerProfile profile) async {
    if (_serverManager.activeServer?.id == profile.id) return;
    HapticFeedback.mediumImpact();
    await _serverManager.switchServer(profile.id);
  }

  @override
  Widget build(BuildContext context) {
    final theme = locator<ThemeManager>().current;
    
    return Material(
      color: Colors.transparent,
      child: Stack(
        children: [
          // 点击背景关闭
          Positioned.fill(
            child: GestureDetector(
              onTap: widget.onClose,
              behavior: HitTestBehavior.opaque,
              child: Container(color: Colors.black.withValues(alpha: 0.1)),
            ),
          ),
          
          // 居中窗口
          Positioned(
            left: 0,
            right: 0,
            bottom: 104,
            child: Center(
              child: FadeTransition(
              opacity: _fadeAnimation,
              child: ScaleTransition(
                scale: _scaleAnimation,
                child: Hero(
                  tag: 'server_overlay',
                  child: MobileIOSBlurContainer(
                    width: 450,
                    height: 480,
                    forceBlur: true,
                    sigma: 40,
                    backgroundColor: Colors.white.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.15),
                      width: 0.8,
                    ),
                    padding: const EdgeInsets.all(24),
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 350),
                      switchInCurve: Curves.easeOutQuad, // 更加平滑的曲线
                      switchOutCurve: Curves.easeInQuad,
                      layoutBuilder: (currentChild, previousChildren) => Stack(
                          alignment: Alignment.centerLeft, // 固定对齐方式
                          children: [
                            ...previousChildren.map((e) => IgnorePointer(child: e)),
                            ?currentChild,
                          ],
                        ),
                      transitionBuilder: (child, animation) {
                        final isForm = child.key == const ValueKey('form');
                        final slideOffset = isForm 
                          ? Tween<Offset>(begin: const Offset(0.08, 0), end: Offset.zero).animate(
                              CurvedAnimation(parent: animation, curve: Curves.easeOutCubic))
                          : Tween<Offset>(begin: const Offset(-0.08, 0), end: Offset.zero).animate(
                              CurvedAnimation(parent: animation, curve: Curves.easeOutCubic));
                        
                        return FadeTransition(
                          opacity: animation,
                          child: SlideTransition(
                            position: slideOffset,
                            child: RepaintBoundary(child: child), // 隔离重绘区域
                          ),
                        );
                      },
                      child: _currentView == _ServerView.list
                        ? Column(
                            key: const ValueKey('list'),
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildHeader(theme),
                              const SizedBox(height: 24),
                              Expanded(child: _buildServerList(theme)),
                            ],
                          )
                        : _ServerFormView(
                            key: const ValueKey('form'),
                            profile: _editingProfile,
                            onBack: () => setState(() => _currentView = _ServerView.list),
                            onSuccess: () => setState(() => _currentView = _ServerView.list),
                          ),
                    ),
                  ),
                ),
              ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(AppTheme theme) => Row(
        children: [
          const Text(
            '媒体服务器',
            style: TextStyle(
              color: Colors.white,
              fontSize: 24,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.5,
            ),
          ),
          const Spacer(),
          _HeaderButton(
            icon: _isPinging ? CupertinoIcons.arrow_2_circlepath : CupertinoIcons.refresh,
            onTap: _isPinging ? null : _pingAllServers,
            isLoading: _isPinging,
            theme: theme,
          ),
          const SizedBox(width: 8),
          _HeaderButton(
            icon: CupertinoIcons.plus,
            onTap: _navigateToAddServer,
            theme: theme,
          ),
        ],
      );

  Widget _buildServerList(AppTheme theme) {
    final servers = _serverManager.servers;
    
    if (servers.isEmpty) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              CupertinoIcons.antenna_radiowaves_left_right,
              size: 48,
              color: Colors.white12,
            ),
            SizedBox(height: 16),
            Text(
              '暂无服务器',
              style: TextStyle(
                color: Colors.white38,
                fontSize: 16,
              ),
            ),
          ],
        ),
      );
    }

    return ListView.separated(
      physics: const BouncingScrollPhysics(),
      itemCount: servers.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final server = servers[index];
        return RepaintBoundary(
          child: ServerCard(
            key: ValueKey(server.id),
            profile: server,
            isActive: _serverManager.activeServer?.id == server.id,
            pingMs: _pingResults[server.id],
            onTap: () => _handleSwitchServer(server),
            onEdit: () => _navigateToEditServer(server),
            onDelete: () => _serverManager.removeServer(server.id),
            onRemark: (remark) => _serverManager.updateServer(server.copyWith(remark: remark)),
          ),
        );
      },
    );
  }
}

class _HeaderButton extends StatelessWidget {
  const _HeaderButton({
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
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: isLoading
              ? Center(
                  child: CupertinoActivityIndicator(
                    radius: 8,
                    color: Colors.white.withValues(alpha: 0.7),
                  ),
                )
              : Icon(
                  icon,
                  size: 20,
                  color: Colors.white.withValues(alpha: 0.7),
                ),
        ),
      );
}

class _ServerFormView extends StatelessWidget {
  const _ServerFormView({
    super.key,
    this.profile,
    required this.onBack,
    required this.onSuccess,
  });

  final ServerProfile? profile;
  final VoidCallback onBack;
  final VoidCallback onSuccess;

  @override
  Widget build(BuildContext context) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            GestureDetector(
              onTap: onBack,
              behavior: HitTestBehavior.opaque,
              child: const Icon(
                CupertinoIcons.back,
                color: Colors.white70,
                size: 24,
              ),
            ),
            const SizedBox(width: 8),
            Text(
              profile == null ? '添加媒体服务器' : '编辑媒体服务器',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.5,
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        Expanded(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            child: ServerForm(
              editProfile: profile,
              onSuccess: onSuccess,
            ),
          ),
        ),
      ],
    );
}
