import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:xremby/core/di/service_locator.dart';
import 'package:xremby/core/error/exceptions.dart';
import 'package:xremby/data/models/server_profile.dart';
import 'package:xremby/data/services/auth/auth_service.dart';
import 'package:xremby/data/services/server_manager.dart';
import 'package:xremby/shared/components/liquid_glass.dart';
import 'package:xremby/shared/theme/theme_manager.dart';

/// 统一的服务器编辑表单组件
class ServerForm extends StatefulWidget {
  const ServerForm({
    super.key,
    this.editProfile,
    required this.onSuccess,
    this.onCancel,
  });

  final ServerProfile? editProfile;
  final VoidCallback onSuccess;
  final VoidCallback? onCancel;

  @override
  State<ServerForm> createState() => _ServerFormState();
}

class _ServerFormState extends State<ServerForm> {
  final _nameController = TextEditingController();
  final _hostController = TextEditingController();
  final _portController = TextEditingController(text: '8096');
  final _userController = TextEditingController();
  final _pwdController = TextEditingController();
  bool _useHttps = false;
  bool _isLoading = false;
  bool _obscurePassword = true;

  bool get isEditing => widget.editProfile != null;

  @override
  void initState() {
    super.initState();
    if (widget.editProfile != null) {
      _populateFromProfile(widget.editProfile!);
    }
  }

  void _populateFromProfile(ServerProfile profile) {
    _nameController.text = profile.name;
    _userController.text = profile.userName;

    try {
      final uri = Uri.parse(profile.baseUrl);
      _useHttps = uri.scheme == 'https';
      _hostController.text = uri.host;
      if (uri.port != 0) {
        _portController.text = uri.port.toString();
      }
    } catch (_) {
      _hostController.text = profile.baseUrl;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _hostController.dispose();
    _portController.dispose();
    _userController.dispose();
    _pwdController.dispose();
    super.dispose();
  }

  String _buildUrl() {
    String host = _hostController.text.trim();
    String port = _portController.text.trim();
    final protocol = _useHttps ? 'https://' : 'http://';

    if (port.isEmpty) port = '8096';

    if (host.startsWith('https://')) {
      host = host.substring(8);
    } else if (host.startsWith('http://')) {
      host = host.substring(7);
    }

    if (host.contains('/')) host = host.split('/')[0];
    if (host.contains(':')) {
      final parts = host.split(':');
      host = parts[0];
      if (port == '8096') port = parts[1];
    }

    return '$protocol$host:$port';
  }

  Future<void> _handleSave() async {
    if (_hostController.text.trim().isEmpty || _userController.text.trim().isEmpty) {
      _showError('请填写服务器地址和用户名');
      return;
    }

    setState(() => _isLoading = true);
    HapticFeedback.mediumImpact();

    final serverUrl = _buildUrl();

    try {
      await locator<AuthService>().login(
        serverUrl,
        _userController.text.trim(),
        _pwdController.text,
      );

      if (!mounted) return;

      final auth = locator<AuthService>();
      final serverManager = locator<ServerManager>();

      final profileId = isEditing ? widget.editProfile!.id : ServerManager.generateId();
      final profileName = _nameController.text.trim().isNotEmpty
          ? _nameController.text.trim()
          : auth.userName ?? _userController.text.trim();

      final profile = auth.buildServerProfile(
        id: profileId,
        name: profileName,
      );

      if (isEditing) {
        await serverManager.updateServer(profile);
      } else {
        await serverManager.addServer(profile);
      }

      if (!mounted) return;

      HapticFeedback.heavyImpact();
      widget.onSuccess();
    } catch (e) {
      if (!mounted) return;
      String msg = '连接失败';
      if (e is AppException) {
        msg = e.message;
      } else {
        msg = e.toString();
      }
      _showError(msg);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showError(String msg) {
    if (!mounted) return;
    final theme = locator<ThemeManager>().current;
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: theme.error.withValues(alpha: 0.9),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = locator<ThemeManager>().current;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 核心信息组
        _buildSectionTitle('基本信息'),
        LiquidGlassContainer(
          padding: const EdgeInsets.all(12),
          borderRadius: BorderRadius.circular(20),
          backgroundColor: theme.surface.withValues(alpha: 0.4),
          borderColor: theme.onSurface.withValues(alpha: 0.08),
          child: Column(
            children: [
              _buildModernField(
                controller: _nameController,
                hint: '资源名称 (可选)',
                icon: CupertinoIcons.tag,
              ),
              Divider(height: 1, color: theme.onSurface.withValues(alpha: 0.05)),
              _buildModernField(
                controller: _hostController,
                hint: '服务器地址 (例如: 192.168.1.100)',
                icon: CupertinoIcons.link,
                keyboardType: TextInputType.url,
              ),
              Divider(height: 1, color: theme.onSurface.withValues(alpha: 0.05)),
              Row(
                children: [
                  Expanded(
                    child: _buildModernField(
                      controller: _portController,
                      hint: '端口 (默认 8096)',
                      icon: CupertinoIcons.number,
                      keyboardType: TextInputType.number,
                    ),
                  ),
                  const SizedBox(width: 12),
                  _buildHttpsSwitch(),
                ],
              ),
            ],
          ),
        ),

        const SizedBox(height: 24),

        // 身份验证组
        _buildSectionTitle('访问凭据'),
        LiquidGlassContainer(
          padding: const EdgeInsets.all(12),
          borderRadius: BorderRadius.circular(20),
          backgroundColor: theme.surface.withValues(alpha: 0.4),
          borderColor: theme.onSurface.withValues(alpha: 0.08),
          child: Column(
            children: [
              _buildModernField(
                controller: _userController,
                hint: '用户名',
                icon: CupertinoIcons.person,
              ),
              Divider(height: 1, color: theme.onSurface.withValues(alpha: 0.05)),
              _buildModernField(
                controller: _pwdController,
                hint: '密码 (可选)',
                icon: CupertinoIcons.lock,
                obscure: _obscurePassword,
                suffix: GestureDetector(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() => _obscurePassword = !_obscurePassword);
                  },
                  child: Icon(
                    _obscurePassword ? CupertinoIcons.eye_slash : CupertinoIcons.eye,
                    color: theme.onSurface.withValues(alpha: 0.3),
                    size: 18,
                  ),
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 32),

        // 保存按钮
        SizedBox(
          width: double.infinity,
          height: 56,
          child: CupertinoButton(
            padding: EdgeInsets.zero,
            borderRadius: BorderRadius.circular(16),
            color: _isLoading
                ? theme.primary.withValues(alpha: 0.5)
                : theme.primary,
            onPressed: _isLoading ? null : _handleSave,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              child: _isLoading
                  ? const CupertinoActivityIndicator(color: Colors.white)
                  : const Text(
                      '保存并连接',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.5,
                      ),
                    ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSectionTitle(String title) {
    final theme = locator<ThemeManager>().current;
    return Padding(
      padding: const EdgeInsets.only(left: 8, bottom: 10, top: 8),
      child: Text(
        title.toUpperCase(),
        style: TextStyle(
          color: theme.onSurface.withValues(alpha: 0.3),
          fontSize: 11,
          fontWeight: FontWeight.w800,
          letterSpacing: 1.2,
        ),
      ),
    );
  }

  Widget _buildModernField({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    TextInputType keyboardType = TextInputType.text,
    bool obscure = false,
    Widget? suffix,
  }) => SizedBox(
      height: 44,
      child: TextField(
        controller: controller,
        keyboardType: keyboardType,
        obscureText: obscure,
        style: TextStyle(
          color: Theme.of(context).colorScheme.onSurface,
          fontSize: 14,
        ),
        decoration: InputDecoration(
          prefixIcon: Icon(icon, color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.3), size: 16),
          hintText: hint,
          hintStyle: TextStyle(
            color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.2),
            fontSize: 14,
          ),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 12),
          suffixIcon: suffix,
          suffixIconConstraints: const BoxConstraints(minWidth: 32, minHeight: 32),
        ),
      ),
    );

  Widget _buildHttpsSwitch() {
    final theme = locator<ThemeManager>().current;
    return GestureDetector(
      onTap: () {
        HapticFeedback.lightImpact();
        setState(() => _useHttps = !_useHttps);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: _useHttps ? theme.primary.withValues(alpha: 0.15) : theme.onSurface.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: _useHttps ? theme.primary.withValues(alpha: 0.3) : theme.onSurface.withValues(alpha: 0.1),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'HTTPS',
              style: TextStyle(
                color: _useHttps ? theme.primary : theme.onSurface.withValues(alpha: 0.4),
                fontSize: 11,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(width: 8),
            Transform.scale(
              scale: 0.75,
              child: CupertinoSwitch(
                value: _useHttps,
                activeTrackColor: theme.primary,
                onChanged: (v) {
                  HapticFeedback.lightImpact();
                  setState(() => _useHttps = v);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
