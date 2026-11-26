import 'package:flutter/material.dart';
import 'package:xremby/shared/components/app_background.dart';

/// 液体玻璃背景组件 (Liquid Glass Background)
///
/// 现已代理至 AppBackground 以保证二级界面背景与主界面/设置界面完全一致。
class LiquidBackground extends StatelessWidget {
  const LiquidBackground({super.key});

  @override
  Widget build(BuildContext context) => const AppBackground();
}
