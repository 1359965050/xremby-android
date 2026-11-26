# CI/CD 配置说明

本项目使用 GitHub Actions 进行持续集成和持续部署。

## 🚀 工作流程

### 触发条件
- **Push** 到 `main` 或 `develop` 分支
- **Pull Request** 到 `main` 或 `develop` 分支
- **手动触发** (workflow_dispatch)

### 工作流 Jobs

#### 1. 代码分析 (analyze)
- ✨ 代码格式检查 (`dart format`)
- 🔍 静态代码分析 (`flutter analyze`)
- 📊 代码指标统计

#### 2. 测试 (test)
- 🧪 运行单元测试
- 📈 生成代码覆盖率报告
- 📤 上传覆盖率到 Codecov

#### 3. Android 构建 (build-android)
- 🔨 构建 Debug APK
- 📦 上传构建产物（保留 7 天）

#### 4. Android Release 构建 (build-android-release)
- 🔨 构建 Release APK（仅 main 分支）
- 📦 上传构建产物（保留 30 天）

#### 5. Windows 构建 (build-windows)
- 🔨 构建 Windows 可执行文件
- 📦 上传构建产物（保留 30 天）

#### 6. 安全检查 (security)
- 🔒 检查过期依赖
- 🔍 依赖安全性扫描

## 📋 状态徽章

可以在 README.md 中添加以下徽章显示 CI 状态:

```markdown
![CI](https://github.com/YOUR_USERNAME/xianren_emby_pro/workflows/CI%2FCD%20Pipeline/badge.svg)
```

## 🛠️ 本地运行 CI 检查

在提交代码前，可以本地运行以下命令模拟 CI 检查：

```bash
# 代码格式检查
dart format .

# 静态分析
flutter analyze

# 运行测试
flutter test --coverage

# 构建 Android
flutter build apk --debug

# 构建 Windows
flutter build windows --release
```

## 📝 配置文件

- **工作流配置**: `.github/workflows/ci.yml`
- **代码分析配置**: `analysis_options.yaml`

## 🔧 自定义配置

### 修改 Flutter 版本
编辑 `.github/workflows/ci.yml` 中的 `flutter-version`:

```yaml
- name: 🔧 Setup Flutter
  uses: subosito/flutter-action@v2
  with:
    flutter-version: '3.10.1'  # 修改这里
```

### 添加新的 Job
在 `.github/workflows/ci.yml` 中添加新的 job:

```yaml
your-job-name:
  name: Your Job Display Name
  runs-on: ubuntu-latest
  needs: [analyze]  # 依赖的 jobs
  steps:
    - name: 📥 Checkout Code
      uses: actions/checkout@v4
    # ... 其他步骤
```

## 📊 覆盖率报告

测试覆盖率报告会自动上传到 Codecov。访问以下URL查看：
```
https://codecov.io/gh/YOUR_USERNAME/xianren_emby_pro
```

## ⚙️ 缓存

CI 使用缓存来加速构建：
- Flutter SDK
- Pub 依赖
- Gradle 缓存 (Android)

如需清除缓存，在 GitHub Actions 页面手动删除缓存。

## 🐛 故障排查

### Job 失败常见原因

1. **代码分析失败**
   - 运行 `flutter analyze` 查看具体错误
   - 修复 lint 警告

2. **测试失败**
   - 本地运行 `flutter test` 复现问题
   - 检查测试代码和业务逻辑

3. **构建失败**
   - 检查依赖是否正确安装
   - 查看完整的构建日志

### 跳过 CI 检查

在特殊情况下需要跳过 CI（不推荐），在 commit 消息中添加：
```
[skip ci]
```

## 📌 最佳实践

1. ✅ 提交前本地运行分析和测试
2. ✅ 保持  CI  通过（绿色状态）
3. ✅ 及时修复失败的构建
4. ✅ 定期更新依赖
5. ✅ 提高测试覆盖率

## 🔗 相关链接

- [GitHub Actions 文档](https://docs.github.com/en/actions)
- [Flutter Actions](https://github.com/subosito/flutter-action)
- [Codecov](https://codecov.io/)
