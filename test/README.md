# 测试指南

## 📋 概述

本项目使用 Flutter 测试框架和 Mockito 进行单元测试和集成测试。

## 🧪 测试结构

```
test/
├── core/              # 测试辅助工具
│   ├── structural_matchers.dart
│   ├── test_helper.dart
│   └── test_locator_helper.dart
├── unit/              # 单元测试
│   └── core/
│       ├── error_tracker_test.dart
│       ├── error_handler_test.dart
│       ├── logger_test.dart
│       ├── network/
│       │   ├── dio_client_test.dart
│       │   └── interceptors_test.dart
│       ├── security/
│       │   └── crypto_service_test.dart
│       ├── services/
│       │   ├── api_cache_service_test.dart
│       │   └── connectivity_service_test.dart
│       └── utils/
│           └── tmdb_image_utils_test.dart
│   └── features/
│       └── library_bloc_test.dart
├── features/          # 功能模块测试
│   └── player/
│       ├── player_controller_test.dart
│       ├── player_controller_test_mocks.dart
│       └── player_controller_test_mocks.mocks.dart
├── widget/            # Widget 测试
│   ├── ios_ui_integrity_test.dart
│   └── loading_state_test.dart
├── integration/       # 集成测试
│   └── request_plugin_integration_test.dart
├── normalization_test.dart
└── widget_test.dart
```

## 🚀 运行测试

### 运行所有测试
```bash
flutter test
```

### 运行特定文件的测试
```bash
flutter test test/unit/core/logger_test.dart
```

### 运行带覆盖率的测试
```bash
flutter test --coverage
```

### 查看覆盖率报告
```bash
# Windows
genhtml coverage/lcov.info -o coverage/html
start coverage/html/index.html

# Linux/Mac
genhtml coverage/lcov.info -o coverage/html
open coverage/html/index.html
```

## 📝 编写测试

### 基本测试结构

```dart
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('功能模块名称', () {
    setUp(() {
      // 在每个测试前运行
    });

    tearDown(() {
      // 在每个测试后运行
    });

    test('应该做某事', () {
      // 准备 (Arrange)
      final value = 42;
      
      // 执行 (Act)
      final result = value * 2;
      
      // 断言 (Assert)
      expect(result, equals(84));
    });
  });
}
```

### 使用 Mockito

#### 1. 定义 Mock 类

```dart
import 'package:mockito/annotations.dart';

@GenerateMocks([YourService, AnotherService])
void main() {
  // 测试代码
}
```

#### 2. 生成 Mock 类

```bash
flutter pub run build_runner build
```

#### 3. 使用 Mock

```dart
import 'your_test.mocks.dart';

void main() {
  test('示例测试', () {
    // 创建 Mock
    final mockService = MockYourService();
    
    // 设置行为
    when(mockService.getData()).thenReturn('mock data');
    
    // 使用 Mock
    final result = mockService.getData();
    
    // 验证
    expect(result, equals('mock data'));
    verify(mockService.getData()).called(1);
  });
}
```

### 异步测试

```dart
test('异步操作应该成功', () async {
  // 使用 async/await
  final result = await someAsyncFunction();
  expect(result, equals(expected));
});
```

### Widget 测试

```dart
testWidgets('Widget 应该显示文本', (WidgetTester tester) async {
  // 构建 widget
  await tester.pumpWidget(MyWidget());
  
  // 查找元素
  expect(find.text('Hello'), findsOneWidget);
  
  // 交互
  await tester.tap(find.byType(ElevatedButton));
  await tester.pump();
  
  // 验证结果
  expect(find.text('Clicked'), findsOneWidget);
});
```

## 🎯 测试覆盖目标

| 模块 | 当前覆盖率 | 目标覆盖率 |
|------|-----------|-----------|
| core/error | 100% | 100% |
| core/utils | 100% | 100% |
| core/network | 30% | 80% |
| modules/player | 0% | 70% |
| data/services | 0% | 60% |
| **总体** | ~20% | **70%** |

## ✅ 测试检查清单

### 单元测试
- [ ] 所有公共方法都有测试
- [ ] 边界条件已测试
- [ ] 错误情况已测试
- [ ] Mock 使用正确
- [ ] 测试独立性（不依赖其他测试）

### Widget 测试
- [ ] UI 正确渲染
- [ ] 用户交互正常工作
- [ ] 状态变化正确反映在 UI
- [ ] 边缘情况已测试

### 集成测试
- [ ] 关键用户流程已测试
- [ ] 多个组件协同工作
- [ ] 真实环境模拟

## 🔍 调试测试

### 打印调试信息
```dart
test('调试示例', () {
  print('调试信息');
  debugPrint('Flutter 专用打印');
});
```

### 仅运行特定测试
```dart
test('这个测试会运行', () {
  // 测试代码
}, skip: false);

test('这个测试会被跳过', () {
  // 测试代码
}, skip: true);
```

### 设置超时
```dart
test('长时间运行的测试', () async {
  // 测试代码
}, timeout: Timeout(Duration(seconds: 30)));
```

## 🐛 常见问题

### 问题 1: Mock 类未生成
**解决方案**:
```bash
flutter pub run build_runner build --delete-conflicting-outputs
```

### 问题 2: 测试超时
**解决方案**:
- 检查是否有未完成的 Future
- 增加超时时间
- 使用 `await tester.pumpAndSettle()` 等待动画完成

### 问题 3: Widget 测试找不到元素
**解决方案**:
- 使用 `await tester.pump()` 重建 widget
- 检查查找器是否正确
- 使用 `tester.printToConsole` 查看 widget 树

## 📚 最佳实践

1. **遵循 AAA 模式**
   - Arrange（准备）
   - Act（执行）
   - Assert（断言）

2. **测试命名**
   - 使用描述性名称
   - 说明测试的内容和预期结果
   - 例如：`应该在登录失败时显示错误消息`

3. **保持测试独立**
   - 每个测试应该独立运行
   - 不依赖其他测试的执行顺序
   - 使用 `setUp` 和 `tearDown` 管理状态

4. **Mock 最小化**
   - 只 Mock 必要的依赖
   - 优先测试真实实现
   - Mock 外部依赖（网络、数据库等）

5. **快速反馈**
   - 保持测试快速运行（< 1秒/测试）
   - 将慢速测试分离到集成测试

## 🔗 相关资源

- [Flutter 测试文档](https://flutter.dev/docs/testing)
- [Mockito 文档](https://pub.dev/packages/mockito)
- [测试最佳实践](https://flutter.dev/docs/cookbook/testing)

## 📊 当前测试状态

### 已完成的测试 ✅
- ErrorTracker (7 个测试)
- LogService (11 个测试)

### 框架已创建，待实现 🚧
- PlayerController
- 网络拦截器
- DioClient

### 待创建 📋
- AuthService
- EmbyService
- 其他核心服务
