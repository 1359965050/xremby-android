# Xremby 结构完整性校验脚本
# 用法: .\scripts\verify_integrity.ps1

$ErrorActionPreference = "Stop"

Write-Host "开始 Xremby 结构完整性校验..." -ForegroundColor Cyan

# 1. 静态代码分析
Write-Host "[1/3] 正在运行静态分析 (Linter)..." -ForegroundColor Yellow
flutter analyze
if ($LASTEXITCODE -ne 0) {
    Write-Host "静态分析失败。请修复上述错误后再继续。" -ForegroundColor Red
    exit $LASTEXITCODE
}
Write-Host "静态分析通过！" -ForegroundColor Green

# 2. 运行自动化测试
Write-Host "[2/3] 正在运行自动化测试 (Unit & Widget Tests)..." -ForegroundColor Yellow
flutter test --concurrency=1 --coverage
if ($LASTEXITCODE -ne 0) {
    Write-Host "测试未通过。请检查测试报告。" -ForegroundColor Red
    exit $LASTEXITCODE
}
Write-Host "所有测试通过！" -ForegroundColor Green

# 3. 结构合规性扫描 (通过运行特定的扫描测试)
Write-Host "[3/3] 正在执行 UI 结构合规性扫描..." -ForegroundColor Yellow
flutter test test/widget/ios_ui_integrity_test.dart
if ($LASTEXITCODE -ne 0) {
    Write-Host "UI 结构合规性校验失败！检测到非 8px 布局或非 iOS 风格组件。" -ForegroundColor Red
    exit $LASTEXITCODE
}
Write-Host "UI 结构校验通过！" -ForegroundColor Green

Write-Host "`n✅ 所有校验已完成，项目结构完整且符合规范。" -ForegroundColor Green
