import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

extension StructuralIntegrityExtension on WidgetTester {
  /// 验证指定 Finder 及其所有 Padding 子组件是否符合 8px 原则
  void verify8pxLayout(Finder finder) {
    final widgets = widgetList<Widget>(
      find.descendant(of: finder, matching: find.byType(Padding), matchRoot: true),
    );

    for (final widget in widgets) {
      if (widget is Padding) {
        final padding = widget.padding;
        if (padding is EdgeInsets) {
          _expectMultipleOf8(padding.left, 'Padding left', widget);
          _expectMultipleOf8(padding.right, 'Padding right', widget);
          _expectMultipleOf8(padding.top, 'Padding top', widget);
          _expectMultipleOf8(padding.bottom, 'Padding bottom', widget);
        }
      }
    }

    // 同样验证 SizedBox 的宽高
    final sizedBoxes = widgetList<SizedBox>(
      find.descendant(of: finder, matching: find.byType(SizedBox)),
    );

    for (final box in sizedBoxes) {
      if (box.width != null) {
        _expectMultipleOf8(box.width!, 'SizedBox width', box);
      }
      if (box.height != null) {
        _expectMultipleOf8(box.height!, 'SizedBox height', box);
      }
    }
  }

  void _expectMultipleOf8(double value, String label, Widget widget) {
    // 允许 0, 0.5 或 1.0 (常用细微尺寸)
    if (value != 0 && value != 0.5 && value != 1.0) {
      expect(
        value % 8 == 0,
        true,
        reason: '$label: $value is not a multiple of 8. Widget: $widget',
      );
    }
  }

  /// 验证是否正确使用了 iOS 风格的毛玻璃容器
  void verifyiOSStyle(Finder finder) {
    // 检查是否包含 BackdropFilter
    final backdropFinder = find.byType(BackdropFilter);
    if (backdropFinder.evaluate().isEmpty) {
      debugPrint('Warning: BackdropFilter not found in ${finder.toString()}');
    }
    
    expect(
      backdropFinder,
      findsAtLeastNWidgets(1),
      reason: 'Should contain at least one BackdropFilter for iOS style',
    );
    
    // 检查是否包裹在 RepaintBoundary 中以优化性能
    expect(
      find.descendant(of: finder, matching: find.byType(RepaintBoundary), matchRoot: true),
      findsAtLeastNWidgets(1),
      reason: 'Should be wrapped in RepaintBoundary for performance',
    );
  }
}
