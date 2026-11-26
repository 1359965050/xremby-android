# Shared 目录

## 📋 职责定义

存放**纯 UI 组件和通用工具类**，不包含业务逻辑，具有高度可复用性，甚至可以在不同项目间复用。

## ✨ 核心特征

- ✅ 无业务逻辑（仅处理展示和交互）
- ✅ 只依赖 Flutter SDK 和通用第三方库
- ✅ 高度可复用（跨页面、跨项目）
- ✅ 接口清晰、参数化配置

## 📁 目录结构

```
shared/
├── utils/          # 通用工具类
│   └── scroll_state_manager.dart
└── widgets/        # 通用 UI 组件
    ├── anim/       # 动画组件
    │   └── spectrum_anim.dart
    ├── buttons/    # 按钮组件（待添加）
    ├── cards/      # 卡片组件
    │   ├── poster_card.dart
    │   └── skeleton_poster.dart
    ├── desktop/    # 桌面端组件
    │   └── custom_title_bar.dart
    ├── effects/    # 特效组件（待添加）
    └── media/      # 媒体组件
        └── emby_image.dart
```

## 🎨 当前组件清单

### Utils（工具类）

#### scroll_state_manager.dart
**职责**：管理滚动状态的保存和恢复

**使用场景**：
- 页面切换时保持滚动位置
- 列表数据更新后恢复滚动状态

### Widgets（UI 组件）

#### 1. 动画组件（anim）

##### spectrum_anim.dart
**职责**：音频频谱可视化动画

**使用场景**：
- 音乐播放界面
- 音频可视化效果

#### 2. 卡片组件（cards）

##### poster_card.dart
**职责**：媒体海报卡片，支持悬停效果

**特性**：
- 智能图片选择（Primary/Backdrop）
- 悬停显示标题
- Hero 动画支持

**使用场景**：
- 首页媒体列表
- 媒体库网格展示

##### skeleton_poster.dart
**职责**：海报卡片骨架屏（加载占位符）

**使用场景**：
- 数据加载时的占位显示
- 优化用户体验

#### 3. 桌面端组件（desktop）

##### custom_title_bar.dart
**职责**：自定义窗口标题栏

**使用场景**：
- Windows/macOS/Linux 桌面应用
- 替换默认标题栏

#### 4. 媒体组件（media）

##### emby_image.dart
**职责**：Emby 图片加载组件，带缓存和占位符

**特性**：
- 自动缓存管理
- 加载失败占位图
- Hero 动画支持
- 响应式尺寸

**使用场景**：
- 所有需要显示 Emby 图片的地方
- 海报、背景图、头像等

> **注意**：虽然 `emby_image.dart` 与 Emby 业务耦合，但作为通用图片加载组件，放在 shared 是合理的。它处理的是"如何展示图片"而非"展示什么内容"。

## 🔧 开发规范

### ✅ 应该放在 shared 的内容

- 纯 UI 展示组件（无业务逻辑）
- 通用动画效果
- 可复用的工具函数
- 跨项目可用的组件

**示例**：
```dart
// ✅ 正确：纯 UI 组件
shared/
└── widgets/
    └── buttons/
        └── gradient_button.dart  // 渐变按钮，可配置颜色和文字

// ✅ 正确：通用工具
shared/
└── utils/
    └── date_formatter.dart  // 日期格式化工具
```

### ❌ 不应该放在 shared 的内容

- 包含业务逻辑的组件
- API 调用相关代码
- 状态管理相关代码
- 特定于某个页面的组件

**示例**：
```dart
// ❌ 错误：包含业务逻辑
shared/
└── widgets/
    └── login_form.dart  // 登录表单包含验证逻辑，应放在 features/login/

// ❌ 错误：包含 API 调用
shared/
└── utils/
    └── emby_api_client.dart  // 应放在 data/api/
```

## 🔗 依赖关系

```
✅ shared → Flutter SDK
✅ shared → 通用第三方库（如 cached_network_image）

❌ shared → modules       (不应依赖业务模块)
❌ shared → features      (不应依赖具体页面)
❌ shared → data          (不应依赖数据层)
❌ shared → core          (谨慎依赖，仅限通用工具)
```

## 📝 添加新组件的检查清单

在添加新组件前，请确认：

- [ ] 该组件是否为纯 UI 组件（无业务逻辑）？
- [ ] 该组件是否可以在不同页面/项目间复用？
- [ ] 该组件的所有行为是否可通过参数配置？
- [ ] 该组件是否不依赖特定的业务数据结构？

如果以上问题的答案都是"是"，那么这个组件适合放在 `shared/` 目录。

## 💡 最佳实践

### 1. 参数化配置

```dart
// ✅ 好的实践：所有配置通过参数传入
class CustomCard extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? leading;
  final VoidCallback? onTap;
  final Color? backgroundColor;
  
  const CustomCard({
    required this.title,
    this.subtitle,
    this.leading,
    this.onTap,
    this.backgroundColor,
  });
}

// ❌ 不好的实践：硬编码业务逻辑
class MediaCard extends StatelessWidget {
  final String mediaId;
  
  @override
  Widget build(BuildContext context) {
    // ❌ 不应该在 shared 组件中调用 API
    final media = ApiClient().getMedia(mediaId);
    return ...;
  }
}
```

### 2. 组件文档

每个组件应包含清晰的文档注释：

```dart
/// 海报卡片组件
///
/// 用于展示媒体内容的海报图片，支持悬停显示标题。
///
/// 示例：
/// ```dart
/// PosterCard(
///   item: embyItem,
///   aspectRatio: 2/3,
///   onTap: () => navigateToDetail(),
/// )
/// ```
class PosterCard extends StatelessWidget {
  // ...
}
```

### 3. 遵循单一职责

每个组件只做一件事，做好一件事：

```dart
// ✅ 好的实践：单一职责
class LoadingSpinner extends StatelessWidget { ... }
class ErrorMessage extends StatelessWidget { ... }

// ❌ 不好的实践：职责混杂
class SmartWidget extends StatelessWidget {
  // 既显示加载，又显示错误，又显示内容
  // 应拆分成多个独立组件
}
```

### 4. 样式主题化

使用 Theme 和 context 获取样式，避免硬编码：

```dart
// ✅ 好的实践：使用主题
Text(
  title,
  style: Theme.of(context).textTheme.titleMedium,
)

// ❌ 不好的实践：硬编码样式
Text(
  title,
  style: TextStyle(fontSize: 16, color: Colors.black),
)
```

## 🧪 测试建议

Shared 组件应易于测试：

```dart
testWidgets('PosterCard displays title on hover', (tester) async {
  await tester.pumpWidget(
    MaterialApp(
      home: PosterCard(
        item: mockItem,
        onTap: () {},
      ),
    ),
  );
  
  // 测试悬停效果
  final gesture = await tester.createGesture(kind: PointerDeviceKind.mouse);
  await gesture.addPointer(location: Offset.zero);
  addTearDown(gesture.removePointer);
  await tester.pump();
  
  expect(find.text(mockItem.name), findsOneWidget);
});
```

## 📚 参考资源

- [Flutter Widget 开发最佳实践](https://flutter.dev/docs/development/ui/widgets-intro)
- [Material Design Components](https://material.io/components)
- [Flutter 性能优化指南](https://flutter.dev/docs/perf/rendering)
