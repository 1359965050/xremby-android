import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:xremby/features/player/data/services/danmu_settings.dart';
import 'package:xremby/features/player/logic/managers/danmu_manager.dart';
import 'package:xremby/features/player/presentation/mobile/widgets/components/mobile_player_side_panel.dart';

class MobilePlayerDanmuSettingsPanel extends StatelessWidget {
  const MobilePlayerDanmuSettingsPanel({super.key});

  @override
  Widget build(BuildContext context) {
    final danmuManager = context.watch<DanmuManager>();

    return MobilePlayerSidePanel(
      title: '弹幕配置',
      icon: CupertinoIcons.settings,
      width: 240, // 调整为 240 以彻底解决 Row 溢出问题
      child: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(8, 4, 8, 100), // 优化左右 padding 为 8，增加内容可用宽度
        children: [
          _buildSectionHeader('样式设置'),
          _buildGroup(
            children: [
              _buildStepperTile(
                '字体大小',
                '${danmuManager.option.fontSize.toInt()}px',
                onMinus: () => danmuManager.updateSettings(
                    (s) => s.fontSize = (s.fontSize - 1).clamp(12, 48)),
                onPlus: () => danmuManager.updateSettings(
                    (s) => s.fontSize = (s.fontSize + 1).clamp(12, 48)),
              ),
              _buildStepperTile(
                '透明度',
                '${(danmuManager.option.opacity * 100).toInt()}%',
                onMinus: () => danmuManager.updateSettings(
                    (s) => s.opacity = (s.opacity - 0.1).clamp(0.1, 1.0)),
                onPlus: () => danmuManager.updateSettings(
                    (s) => s.opacity = (s.opacity + 0.1).clamp(0.1, 1.0)),
              ),
              _buildStepperTile(
                '播放速度',
                '${danmuManager.option.speed.toStringAsFixed(1)}x',
                onMinus: () => danmuManager.updateSettings(
                    (s) => s.speed = (s.speed - 0.1).clamp(0.5, 3.0)),
                onPlus: () => danmuManager.updateSettings(
                    (s) => s.speed = (s.speed + 0.1).clamp(0.5, 3.0)),
                showDivider: false,
              ),
            ],
          ),
          const SizedBox(height: 16),
          _buildSectionHeader('显示范围'),
          _buildGroup(
            children: [
              _buildSliderTile(
                '占屏比例',
                value: danmuManager.option.area,
                label: '${(danmuManager.option.area * 100).toInt()}%',
                onChanged: (v) => danmuManager.updateSettings((s) => s.area = v),
              ),
              _buildSliderTile(
                '最大同屏',
                value: (DanmuSettings.instance.maxCount - 40) /
                    50, // 映射 40..90 到 0..1
                label: '${DanmuSettings.instance.maxCount}',
                onChanged: (v) => danmuManager
                    .updateSettings((s) => s.maxCount = (v * 50 + 40).toInt()),
              ),
              _buildSliderTile(
                '弹幕间距',
                value: (DanmuSettings.instance.lineSpacing - 1.0) /
                    1.0, // 映射 1.0..2.0 到 0..1
                label:
                    '${DanmuSettings.instance.lineSpacing.toStringAsFixed(2)}x',
                onChanged: (v) =>
                    danmuManager.updateSettings((s) => s.lineSpacing = v * 1.0 + 1.0),
                showDivider: false,
              ),
              _buildSliderTile(
                '同步偏移',
                value: (danmuManager.option.delay + 10) / 20, // 映射 -10..10 到 0..1
                label: '${danmuManager.option.delay.toStringAsFixed(1)}s',
                onChanged: (v) =>
                    danmuManager.updateSettings((s) => s.delay = v * 20 - 10),
                showDivider: false,
              ),
            ],
          ),
          const SizedBox(height: 16),
          _buildSectionHeader('过滤与特效'),
          _buildGroup(
            children: [
              _buildSwitchTile(
                '显示顶部',
                !danmuManager.option.hideTop,
                onChanged: (v) => danmuManager.updateSettings((s) => s.showTop = v),
              ),
              _buildSwitchTile(
                '显示底部',
                !danmuManager.option.hideBottom,
                onChanged: (v) =>
                    danmuManager.updateSettings((s) => s.showBottom = v),
              ),
              _buildSwitchTile(
                '显示滚动',
                !danmuManager.option.hideScroll,
                onChanged: (v) =>
                    danmuManager.updateSettings((s) => s.showScroll = v),
              ),
              _buildSwitchTile(
                '文本描边',
                danmuManager.option.showOutline,
                onChanged: (v) =>
                    danmuManager.updateSettings((s) => s.showOutline = v),
              ),
              _buildSwitchTile(
                '彩色弹幕',
                danmuManager.option.showColor,
                onChanged: (v) =>
                    danmuManager.updateSettings((s) => s.showColor = v),
                showDivider: false,
              ),
            ],
          ),
          const SizedBox(height: 24),
          _buildResetButton(danmuManager),
        ],
      ),
    );
  }



  Widget _buildSectionHeader(String title) => Padding(
    padding: const EdgeInsets.only(left: 4, bottom: 8),
    child: Text(
      title.toUpperCase(),
      style: TextStyle(
        color: Colors.white.withValues(alpha: 0.3),
        fontSize: 12,
        fontWeight: FontWeight.w700,
        letterSpacing: 1.2,
      ),
    ),
  );

  Widget _buildGroup({required List<Widget> children}) => DecoratedBox(
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: 0.05),
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: Colors.white.withValues(alpha: 0.08), width: 0.5),
    ),
    child: Column(children: children),
  );

  Widget _buildSwitchTile(
    String title,
    bool value, {
    IconData? icon,
    required ValueChanged<bool> onChanged,
    Color activeColor = const Color(0xFF34C759),
    bool showDivider = true,
  }) => Column(
    children: [
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Row(
          children: [
            if (icon != null) ...[
              Icon(icon, color: Colors.white70, size: 18),
              const SizedBox(width: 8),
            ],
            Text(
              title,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 14,
                fontWeight: FontWeight.normal,
              ),
            ),
            const Spacer(),
            Transform.scale(
              scale: 0.8,
              child: CupertinoSwitch(
                value: value,
                onChanged: onChanged,
                activeTrackColor: activeColor,
              ),
            ),
          ],
        ),
      ),
      if (showDivider) _buildDivider(),
    ],
  );

  Widget _buildStepperTile(String title, String value, {required VoidCallback onMinus, required VoidCallback onPlus, bool showDivider = true}) => Column(
    children: [
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        child: Row(
          children: [
            Text(title, style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.normal)),
            const Spacer(),
            _StepperIcon(icon: CupertinoIcons.minus, onTap: onMinus),
            Container(
              constraints: const BoxConstraints(minWidth: 44),
              alignment: Alignment.center,
              child: Text(value, style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold, fontFamily: 'monospace')),
            ),
            _StepperIcon(icon: CupertinoIcons.plus, onTap: onPlus),
          ],
        ),
      ),
      if (showDivider) _buildDivider(),
    ],
  );

  Widget _buildSliderTile(String title, {required double value, required String label, required ValueChanged<double> onChanged, bool showDivider = true}) => Column(
    children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 4),
        child: Column(
          children: [
            Row(
              children: [
                Text(title, style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.normal)),
                const Spacer(),
                Text(label, style: const TextStyle(color: Colors.white38, fontSize: 11, fontWeight: FontWeight.bold)),
              ],
            ),
            SizedBox(
              height: 32,
              child: CupertinoSlider(
                value: value,
                onChanged: onChanged,
                activeColor: Colors.white70,
              ),
            ),
          ],
        ),
      ),
      if (showDivider) _buildDivider(),
    ],
  );

  Widget _buildDivider() => Padding(
    padding: const EdgeInsets.only(left: 16),
    child: Divider(color: Colors.white.withValues(alpha: 0.05), height: 1),
  );

  Widget _buildResetButton(DanmuManager manager) => CupertinoButton(
    padding: EdgeInsets.zero,
    onPressed: manager.resetSettings,
    child: Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFFF3B30).withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: const Text(
        '还原默认配置',
        style: TextStyle(color: Color(0xFFFF453A), fontSize: 14, fontWeight: FontWeight.w600),
        textAlign: TextAlign.center,
      ),
    ),
  );
}

class _StepperIcon extends StatelessWidget {
  const _StepperIcon({required this.icon, required this.onTap});
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => CupertinoButton(
    padding: EdgeInsets.zero,
    minimumSize: const Size.square(28),
    onPressed: onTap,
    child: Container(
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Icon(icon, color: Colors.white, size: 12),
    ),
  );
}
