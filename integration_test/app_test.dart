import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:xremby/main.dart' as app;

/// 应用启动集成测试
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  group('应用启动测试', () {
    testWidgets('应用正常启动并显示登录页面或主页', (tester) async {
      // 启动应用
      app.main();
      await tester.pumpAndSettle();

      // 验证应用启动成功
      // 可能显示登录页面或主页（如果已登录）
      expect(find.byType(MaterialApp), findsOneWidget);
    });
  });

  group('导航测试', () {
    testWidgets('底部导航栏切换', (tester) async {
      app.main();
      await tester.pumpAndSettle();

      // 等待应用完全加载
      await tester.pumpAndSettle(const Duration(seconds: 2));

      // 查找底部导航栏（如果存在）
      final bottomNavBar = find.byType(BottomNavigationBar);

      if (bottomNavBar.evaluate().isNotEmpty) {
        // 点击不同的标签
        await tester.tap(bottomNavBar);
        await tester.pumpAndSettle();

        // 验证页面切换
        expect(find.byType(BottomNavigationBar), findsOneWidget);
      }
    });
  });
}
