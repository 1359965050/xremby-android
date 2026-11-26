import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:uuid/uuid.dart';
import 'package:xremby/features/player/data/models/danmu_source.dart';
import 'package:xremby/features/settings/logic/settings_cubit.dart';
import 'package:xremby/features/settings/logic/settings_state.dart';
import 'package:xremby/features/settings/presentation/pages/danmu_library_selector_page.dart';
import 'package:xremby/features/settings/presentation/settings_ui_delegate.dart';
import 'package:xremby/shared/components/app_background.dart';
import 'package:xremby/shared/modules/app_bar/xremby_app_bar.dart';
import 'package:xremby/shared/theme/app_theme.dart';
import 'package:xremby/shared/ui/kit/ios_settings_tile.dart';

class DanmuSettingsPage extends StatefulWidget {
  const DanmuSettingsPage({
    super.key,
    required this.delegate,
    this.isEmbedded = false,
  });

  final SettingsUIDelegate delegate;
  final bool isEmbedded;

  @override
  State<DanmuSettingsPage> createState() => _DanmuSettingsPageState();
}

class _DanmuSettingsPageState extends State<DanmuSettingsPage> {
  bool _showLibrarySelector = false;
  int? _editingSourceIndex;
  DanmuSource? _editingSource;
  bool _isAddingSource = false;

  Widget _buildSectionHeader(
    String title,
    AppTheme theme,
    VoidCallback? onAdd,
  ) => Padding(
    padding: const EdgeInsets.only(left: 8, right: 8, bottom: 8, top: 16),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: TextStyle(
            color: theme.onSurfaceVariant,
            fontSize: 14,
            fontWeight: FontWeight.w400,
          ),
        ),
        if (onAdd != null)
          CupertinoButton(
            padding: EdgeInsets.zero,
            minimumSize: Size.zero,
            onPressed: onAdd,
            child: const Row(
              children: [
                Icon(CupertinoIcons.add, size: 16, color: Color(0xFF007AFF)),
                SizedBox(width: 4),
                Text(
                  '添加弹幕源',
                  style: TextStyle(
                    color: Color(0xFF007AFF),
                    fontSize: 14,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ],
            ),
          ),
      ],
    ),
  );

  Widget _buildCard({
    required List<Widget> children,
    required AppTheme theme,
  }) => Container(
    margin: const EdgeInsets.symmetric(horizontal: 8),
    decoration: BoxDecoration(
      color: theme.surface.withValues(alpha: 0.8),
      borderRadius: BorderRadius.circular(14),
      border: Border.all(
        color: Colors.white.withValues(alpha: 0.08),
        width: 1.2,
      ),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.03),
          blurRadius: 10,
          offset: const Offset(0, 4),
        ),
      ],
    ),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: Column(children: children),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final theme = widget.delegate.theme;

    final content = BlocBuilder<SettingsCubit, SettingsState>(
      builder: (context, state) => RepaintBoundary(
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          transitionBuilder: (child, animation) => FadeTransition(
            opacity: animation,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0.02, 0),
                end: Offset.zero,
              ).animate(
                CurvedAnimation(parent: animation, curve: Curves.easeOutQuart),
              ),
              child: child,
            ),
          ),
          child: _showLibrarySelector && widget.isEmbedded
              ? _buildLibrarySelectorView(theme, state)
              : (_isAddingSource || _editingSource != null) && widget.isEmbedded
                  ? _buildSourceEditView(theme, widget.delegate)
                  : _buildMainDanmuView(theme, state),
        ),
      ),
    );

    if (widget.isEmbedded) return content;

    return Stack(
      children: [
        const Positioned.fill(child: AppBackground()),
        Scaffold(
          backgroundColor: Colors.transparent,
          appBar: const XrembyAppBar(title: Text('弹幕设置')),
          body: content,
        ),
      ],
    );
  }

  Widget _buildMainDanmuView(
          AppTheme theme, SettingsState state) =>
      RepaintBoundary(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                key: const ValueKey('main_danmu_view'),
                physics: const BouncingScrollPhysics(),
                padding: EdgeInsets.fromLTRB(
                    widget.isEmbedded ? 0 : 8, 0, widget.isEmbedded ? 0 : 8, 40),
                children: [
                  // 卡片 1: 外观与基础
                  _buildCard(
                    theme: theme,
                    children: [
                      IosSettingsTile(
                        icon: Icons.history_rounded,
                        iconBackgroundColor: const Color(0xFF007AFF),
                        title: '记住弹幕源',
                        theme: theme,
                        showDivider: false,
                        trailingWidget: CupertinoSwitch(
                          value: state.isRememberDanmuSourceEnabled,
                          onChanged: (val) => widget.delegate.onRememberDanmuSourceToggled?.call(val),
                          activeTrackColor: const Color(0xFF34C759),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),

                  // 卡片 3: 选择性弹幕
                  _buildCard(
                    theme: theme,
                    children: [
                      IosSettingsTile(
                        icon: Icons.filter_list_rounded,
                        iconBackgroundColor: const Color(0xFF5856D6),
                        title: '选择性弹幕',
                        subtitle: '针对特定媒体库禁用弹幕功能',
                        theme: theme,
                        onTap: () {
                          if (widget.isEmbedded) {
                            setState(() => _showLibrarySelector = true);
                          } else {
                            Navigator.push(
                              context,
                              CupertinoPageRoute<void>(
                                builder: (_) => DanmuLibrarySelectorPage(
                                  delegate: widget.delegate,
                                ),
                              ),
                            );
                          }
                        },
                        showDivider: false,
                      ),
                    ],
                  ),

                  // 弹幕源管理
                  _buildSectionHeader(
                    '弹幕源',
                    theme,
                    () {
                      if (widget.isEmbedded) {
                        setState(() => _isAddingSource = true);
                      } else {
                        _showAddSourceSheet(context);
                      }
                    },
                  ),
                  _buildCard(
                    theme: theme,
                    children: state.danmuSources.isEmpty
                        ? [
                            Padding(
                              padding: const EdgeInsets.all(16.0),
                              child: Text(
                                '暂无弹幕源',
                                style: TextStyle(
                                  color: theme.onSurfaceVariant,
                                ),
                              ),
                            ),
                          ]
                        : List.generate(state.danmuSources.length, (index) {
                            final source = state.danmuSources[index];
                            return IosSettingsTile(
                              icon: Icons.cloud_rounded,
                              iconBackgroundColor: const Color(0xFFFF9500),
                              title: source.name,
                              subtitle: source.url,
                              theme: theme,
                              onTap: () {
                                if (widget.isEmbedded) {
                                  setState(() {
                                    _editingSource = source;
                                    _editingSourceIndex = index;
                                  });
                                } else {
                                  _showSourceSheet(
                                    context,
                                    index: index,
                                    source: source,
                                  );
                                }
                              },
                              showDivider: index < state.danmuSources.length - 1,
                              onLongPress: () => widget.delegate.onDefaultDanmuSourceChanged?.call(source.id),
                              trailingWidget: source.isActive
                                  ? const Icon(
                                      CupertinoIcons.check_mark,
                                      color: Color(0xFF007AFF),
                                      size: 18,
                                    )
                                  : null,
                            );
                          }),
                  ),
                ],
              ),
            ),
          ],
        ),
      );

  Widget _buildLibrarySelectorView(AppTheme theme, SettingsState state) =>
      Column(
        key: const ValueKey('library_selector_view'),
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CupertinoButton(
                padding: EdgeInsets.zero,
                onPressed: () => setState(() => _showLibrarySelector = false),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(CupertinoIcons.left_chevron,
                        size: 18, color: theme.primary),
                    const SizedBox(width: 4),
                    Text(
                      '返回',
                      style: TextStyle(
                        color: theme.primary,
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '选择性弹幕',
            style: TextStyle(
              color: theme.onSurface,
              fontSize: 24,
              fontWeight: FontWeight.bold,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: DanmuLibrarySelectorPage(
              isEmbedded: true,
              delegate: widget.delegate,
            ),
          ),
        ],
      );

  Widget _buildSourceEditView(AppTheme theme, SettingsUIDelegate delegate) =>
      _DanmuSourceEditView(
        key: const ValueKey('source_edit_view'),
        index: _editingSourceIndex,
        source: _editingSource,
        delegate: delegate,
        isEmbedded: true,
        theme: theme,
        onCancel: () => setState(() {
          _editingSource = null;
          _editingSourceIndex = null;
          _isAddingSource = false;
        }),
      );


  void _showSourceSheet(
    BuildContext context, {
    int? index,
    DanmuSource? source,
  }) =>
      showCupertinoModalPopup<void>(
        context: context,
        builder: (popupContext) => _DanmuSourceEditView(
          index: index,
          source: source,
          delegate: widget.delegate,
          theme: widget.delegate.theme,
          onCancel: () {}, // Not used in modal mode
        ),
      );

  void _showAddSourceSheet(BuildContext context) {
    _showSourceSheet(context);
  }

}
class _DanmuSourceEditView extends StatefulWidget {
  const _DanmuSourceEditView({
    super.key,
    this.index,
    this.source,
    required this.delegate,
    this.isEmbedded = false,
    required this.theme,
    required this.onCancel,
  });

  final int? index;
  final DanmuSource? source;
  final SettingsUIDelegate delegate;
  final bool isEmbedded;
  final AppTheme theme;
  final VoidCallback onCancel;

  @override
  State<_DanmuSourceEditView> createState() => _DanmuSourceEditViewState();
}

class _DanmuSourceEditViewState extends State<_DanmuSourceEditView> {
  late TextEditingController _nameController;
  late TextEditingController _urlController;
  late bool _isActive;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.source?.name ?? '');
    _urlController = TextEditingController(text: widget.source?.url ?? '');
    _isActive =
        widget.source?.isActive ?? (widget.index != null ? false : true);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _urlController.dispose();
    super.dispose();
  }

  void _save() {
    final name = _nameController.text.trim();
    final url = _urlController.text.trim();
    if (name.isNotEmpty && url.isNotEmpty) {
      final newSource = DanmuSource(
        id: widget.source?.id ?? const Uuid().v4(),
        name: name,
        url: url,
        isActive: _isActive,
      );
      if (widget.index != null && widget.source != null) {
        widget.delegate.onUpdateDanmuSource?.call(newSource);
      } else {
        widget.delegate.onAddDanmuSource?.call(newSource);
      }
      if (widget.isEmbedded) {
        widget.onCancel();
      } else {
        Navigator.pop(context);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.index != null && widget.source != null;

    if (widget.isEmbedded) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              CupertinoButton(
                padding: EdgeInsets.zero,
                onPressed: widget.onCancel,
                child: Row(
                  children: [
                    Icon(CupertinoIcons.left_chevron,
                        size: 18, color: widget.theme.primary),
                    const SizedBox(width: 4),
                    Text('返回',
                        style: TextStyle(
                            color: widget.theme.primary, fontSize: 16)),
                  ],
                ),
              ),
              CupertinoButton(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                onPressed: _save,
                child: Text('保存',
                    style: TextStyle(
                        color: widget.theme.primary,
                        fontWeight: FontWeight.bold)),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            isEdit ? '编辑弹幕源' : '添加弹幕源',
            style: TextStyle(
              color: widget.theme.onSurface,
              fontSize: 24,
              fontWeight: FontWeight.bold,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: ListView(
              children: [
                _buildFieldLabel('名称'),
                const SizedBox(height: 8),
                _buildTextField(_nameController, '输入弹幕源名称', !isEdit),
                const SizedBox(height: 20),
                _buildFieldLabel('接口地址'),
                const SizedBox(height: 8),
                _buildTextField(_urlController, '例如：https://api.dandanplay.net',
                    false, TextInputType.url),
                const SizedBox(height: 24),
                _buildDefaultToggle(),
                if (isEdit) ...[
                  const SizedBox(height: 32),
                  _buildDeleteButton(),
                ],
              ],
            ),
          ),
        ],
      );
    }

    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    return AnimatedPadding(
      duration: const Duration(milliseconds: 150),
      curve: Curves.easeOutQuad,
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        decoration: BoxDecoration(
          color: widget.theme.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.2),
              blurRadius: 20,
              offset: const Offset(0, -5),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 8),
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: widget.theme.onSurface.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    CupertinoButton(
                      padding: EdgeInsets.zero,
                      onPressed: () => Navigator.pop(context),
                      child: Text('取消',
                          style: TextStyle(
                              color: widget.theme.onSurfaceVariant,
                              fontSize: 16)),
                    ),
                    Text(
                      isEdit ? '编辑弹幕源' : '添加弹幕源',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: widget.theme.onSurface,
                      ),
                    ),
                    CupertinoButton(
                      padding: EdgeInsets.zero,
                      onPressed: _save,
                      child: Text('保存',
                          style: TextStyle(
                              color: widget.theme.primary,
                              fontSize: 16,
                              fontWeight: FontWeight.bold)),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _buildFieldLabel('名称'),
                const SizedBox(height: 6),
                _buildTextField(_nameController, '输入弹幕源名称', !isEdit),
                const SizedBox(height: 12),
                _buildFieldLabel('接口地址'),
                const SizedBox(height: 6),
                _buildTextField(_urlController, '例如：https://api.dandanplay.net',
                    false, TextInputType.url),
                const SizedBox(height: 16),
                _buildDefaultToggle(),
                if (isEdit) ...[
                  const SizedBox(height: 16),
                  _buildDeleteButton(),
                ],
                const SizedBox(height: 8),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFieldLabel(String label) => Text(
        label,
        style: TextStyle(color: widget.theme.onSurfaceVariant, fontSize: 13),
      );

  Widget _buildTextField(TextEditingController controller, String placeholder,
          bool autofocus,
          [TextInputType? type]) =>
      CupertinoTextField(
        controller: controller,
        placeholder: placeholder,
        placeholderStyle: TextStyle(
            color: widget.theme.onSurfaceVariant.withValues(alpha: 0.5)),
        autofocus: autofocus,
        keyboardType: type,
        style: TextStyle(color: widget.theme.onSurface),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          color: widget.theme.surfaceVariant.withValues(alpha: 0.5),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: widget.theme.onSurface.withValues(alpha: 0.05)),
        ),
      );

  Widget _buildDefaultToggle() => Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: widget.theme.surfaceVariant.withValues(alpha: 0.5),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: widget.theme.onSurface.withValues(alpha: 0.05)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('设为默认',
                    style:
                        TextStyle(color: widget.theme.onSurface, fontSize: 16)),
                const SizedBox(height: 2),
                Text('默认使用此弹幕源',
                    style: TextStyle(
                        color: widget.theme.onSurfaceVariant, fontSize: 12)),
              ],
            ),
            CupertinoSwitch(
              activeTrackColor: const Color(0xFF34C759),
              value: _isActive,
              onChanged: (val) => setState(() => _isActive = val),
            ),
          ],
        ),
      );

  Widget _buildDeleteButton() => CupertinoButton(
        padding: EdgeInsets.zero,
        onPressed: () => _showDeleteDialog(context, widget.index!),
        child: Container(
          width: double.infinity,
          height: 54,
          decoration: BoxDecoration(
            color: widget.theme.error.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(27),
            border: Border.all(color: widget.theme.error.withValues(alpha: 0.2)),
          ),
          child: const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(CupertinoIcons.trash, color: Color(0xFFFF453A), size: 20),
              SizedBox(width: 8),
              Text(
                '删除弹幕源',
                style: TextStyle(
                    color: Color(0xFFFF453A),
                    fontSize: 16,
                    fontWeight: FontWeight.w400),
              ),
            ],
          ),
        ),
      );

  void _showDeleteDialog(BuildContext context, int index) =>
      showCupertinoDialog<void>(
        context: context,
        builder: (dialogContext) => CupertinoTheme(
          data: const CupertinoThemeData(
            brightness: Brightness.dark,
            primaryColor: Color(0xFF007AFF),
          ),
          child: CupertinoAlertDialog(
            title: const Text('删除弹幕源'),
            content: const Text('确定要删除此弹幕源吗？'),
            actions: [
              CupertinoDialogAction(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('取消'),
              ),
              CupertinoDialogAction(
                isDestructiveAction: true,
                onPressed: () {
                  widget.delegate.onDeleteDanmuSource?.call(widget.source?.id ?? '');
                  Navigator.pop(dialogContext);
                  if (widget.isEmbedded) {
                    widget.onCancel();
                  } else {
                    Navigator.pop(context);
                  }
                },
                child: const Text('删除'),
              ),
            ],
          ),
        ),
      );
}
