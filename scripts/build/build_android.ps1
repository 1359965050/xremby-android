# Android 一键打包脚本
# 读取 pubspec.yaml 版本号 -> Flutter Build APK -> 复制并重命名到 Output

$ErrorActionPreference = "Stop"

$ProjectRoot = Resolve-Path "..\.."
$OutputDir = "$ProjectRoot\Output"
$PubspecPath = "$ProjectRoot\pubspec.yaml"
$ApkSourceDir = "$ProjectRoot\build\app\outputs\flutter-apk"

# 1. 解析版本号
Write-Host "🔍 读取 pubspec.yaml 获取版本号..." -ForegroundColor Cyan
if (-not (Test-Path $PubspecPath)) {
    Write-Host "❌ 找不到 pubspec.yaml 文件!" -ForegroundColor Red
    exit 1
}

$PubspecContent = Get-Content $PubspecPath -Raw
if ($PubspecContent -match "(?m)^version:\s*([\d\.]+)") {
    $Version = $matches[1]
    Write-Host "✅ 当前版本号: $Version" -ForegroundColor Green
} else {
    Write-Host "❌ 无法解析 pubspec.yaml 中的 version 字段!" -ForegroundColor Red
    exit 1
}

# 2. 确保 Output 目录存在
if (-not (Test-Path $OutputDir)) {
    New-Item -ItemType Directory -Force -Path $OutputDir | Out-Null
}

# 3. Flutter Build Android
Write-Host "🔨 开始构建 Flutter Android APK (Release)..." -ForegroundColor Cyan
Set-Location $ProjectRoot

flutter build apk --release

if ($LASTEXITCODE -ne 0) {
    Write-Host "❌ Flutter 编译失败！" -ForegroundColor Red
    exit $LASTEXITCODE
}
Write-Host "✅ Flutter Android 编译完成" -ForegroundColor Green

# 4. 复制并重命名 APK
$SourceApk = "$ApkSourceDir\app-release.apk"
$TargetApk = "$OutputDir\xremby_v${Version}.apk"

if (Test-Path $SourceApk) {
    Copy-Item -Path $SourceApk -Destination $TargetApk -Force
    Write-Host "🎉 打包成功！产物位置: $TargetApk" -ForegroundColor Green
} else {
    Write-Host "❌ 未能在预期路径 ($SourceApk) 找到生成的 APK 文件！" -ForegroundColor Red
    exit 1
}

Write-Host "流程结束。" -ForegroundColor Cyan
exit 0
