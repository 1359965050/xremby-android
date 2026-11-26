import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

/// 统一的 iOS 风格开关组件 (自动绑定 AccentColorManager 强调色)
class AppSwitch extends StatelessWidget {
  const AppSwitch({
    super.key,
    required this.value,
    required this.onChanged,
  });

  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) => CupertinoSwitch(
        value: value,
        activeTrackColor: Theme.of(context).primaryColor,
        onChanged: onChanged,
      );
}
