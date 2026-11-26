# 集成测试指南

## 什么是集成测试？

集成测试用于测试应用的完整用户流程，模拟真实用户操作。

## 运行集成测试

### Android
```bash
flutter test integration_test/app_test.dart
```

### iOS
```bash
flutter test integration_test/app_test.dart
```

### 在真机上运行
```bash
# Android
flutter drive \
  --driver=test_driver/integration_test.dart \
  --target=integration_test/app_test.dart

# iOS
flutter drive \
  --driver=test_driver/integration_test.dart \
  --target=integration_test/app_test.dart
```

## 已创建的集成测试

### 1. app_test.dart
- 应用启动测试
- 导航测试

### 2. offline_flow_test.dart
- 离线模式流程
- 下载内容测试

## 编写集成测试最佳实践

### 1. 使用 pumpAndSettle

```dart
// 等待所有动画和异步操作完成
await tester.pumpAndSettle();

// 等待指定时间
await tester.pumpAndSettle(const Duration(seconds: 2));
```

### 2. 使用 Finder

```dart
// 按文本查找
find.text('登录');

// 按类型查找
find.byType(ElevatedButton);

// 按 Key 查找
find.byKey(Key('login_button'));

// 按图标查找
find.byIcon(Icons.home);
```

### 3. 模拟用户交互

```dart
// 点击
await tester.tap(find.text('登录'));

// 输入文本
await tester.enterText(find.byType(TextField), 'username');

// 滚动
await tester.drag(find.byType(ListView), Offset(0, -300));

// 长按
await tester.longPress(find.text('选项'));
```

### 4. 验证结果

```dart
// 验证文本存在
expect(find.text('成功'), findsOneWidget);

// 验证组件存在
expect(find.byType(HomePage), findsOneWidget);

// 验证不存在
expect(find.text('错误'), findsNothing);
```

## 示例：完整登录流程测试

```dart
testWidgets('用户登录流程', (tester) async {
  // 1. 启动应用
  app.main();
  await tester.pumpAndSettle();

  // 2. 输入用户名
  await tester.enterText(
    find.byKey(Key('username_field')),
    'testuser',
  );

  // 3. 输入密码
  await tester.enterText(
    find.byKey(Key('password_field')),
    'password123',
  );

  // 4. 点击登录按钮
  await tester.tap(find.text('登录'));
  await tester.pumpAndSettle();

  // 5. 验证登录成功
  expect(find.text('主页'), findsOneWidget);
});
```

## 调试技巧

### 1. 截图调试

```dart
await tester.pumpAndSettle();
await binding.takeScreenshot('login_screen');
```

### 2. 打印 Widget 树

```dart
debugDumpApp();
```

### 3. 增加等待时间

```dart
await tester.pumpAndSettle(const Duration(seconds: 5));
```

## 注意事项

1. **测试隔离**：每个测试应该独立运行
2. **清理状态**：测试后清理数据
3. **真实场景**：模拟真实用户操作
4. **异步处理**：正确处理异步操作
5. **错误处理**：测试错误情况

## CI/CD 集成

```yaml
# .github/workflows/test.yml
- name: Run integration tests
  run: flutter test integration_test
```
