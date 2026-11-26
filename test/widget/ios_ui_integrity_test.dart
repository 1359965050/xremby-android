import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:xremby/core/di/service_locator.dart';
import 'package:xremby/features/settings/logic/settings_cubit.dart';
import 'package:xremby/shared/components/liquid_glass.dart';

import '../core/test_helper.dart';
import '../core/test_locator_helper.dart';

void main() {
  setUp(TestLocatorHelper.setup);

  group('iOS UI 结构完整性扫描', () {
    testWidgets('LiquidGlassContainer 应该符合 iOS 风格并遵循 8px 原则', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: BlocProvider<SettingsCubit>.value(
              value: locator<SettingsCubit>(),
              child: const LiquidGlassContainer(
                blurSigma: 20, // 显式设置以防测试环境降级
                padding: EdgeInsets.all(16.0),
                margin: EdgeInsets.all(8.0),
                child: Column(
                  children: [
                    Text('Data'),
                    SizedBox(height: 24.0),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      
      await tester.pump();

      final finder = find.byType(LiquidGlassContainer);
      tester.verifyiOSStyle(finder);
      
      tester.verify8pxLayout(find.byType(Column));
    });
  });
}
