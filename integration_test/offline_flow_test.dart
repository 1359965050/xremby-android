import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:xremby/main.dart' as app;

/// 离线模式集成测试
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  group('离线模式流程测试', () {
    testWidgets('进入离线模式流程', (tester) async {
      // 启动应用
      app.main();
      await tester.pumpAndSettle();

      // 等待应用加载
      await tester.pumpAndSettle(const Duration(seconds: 2));

      // 查找离线模式入口
      // 注意：这里需要根据实际UI调整
      final offlineButton = find.text('离线模式');

      if (offlineButton.evaluate().isNotEmpty) {
        // 点击进入离线模式
        await tester.tap(offlineButton);
        await tester.pumpAndSettle();

        // 验证离线指示器显示
        expect(find.text('离线'), findsWidgets);
      }
    });
  });

  group('下载内容测试', () {
    testWidgets('下载列表显示', (tester) async {
      app.main();
      await tester.pumpAndSettle(const Duration(seconds: 2));

      // 查找下载管理入口
      final downloadIcon = find.byIcon(Icons.download);

      if (downloadIcon.evaluate().isNotEmpty) {
        await tester.tap(downloadIcon.first);
        await tester.pumpAndSettle();

        // 验证下载页面显示
        expect(find.byType(ListView), findsWidgets);
      }
    });
  });
}
