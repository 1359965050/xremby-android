# Windows 一键打包脚本
# 读取 pubspec.yaml 版本号 -> Flutter Build -> ISCC 打包 -> 移动产物到 Output

$ErrorActionPreference = "Stop"

$ProjectRoot = Resolve-Path "..\.."
$OutputDir = "$ProjectRoot\Output"
$PubspecPath = "$ProjectRoot\pubspec.yaml"
$IssPath = "$ProjectRoot\windows_installer.iss"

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

# 3. Flutter Build Windows
Write-Host "🔨 开始构建 Flutter Windows (Release)..." -ForegroundColor Cyan
Set-Location $ProjectRoot

flutter build windows --release

if ($LASTEXITCODE -ne 0) {
    Write-Host "❌ Flutter 编译失败！" -ForegroundColor Red
    exit $LASTEXITCODE
}
Write-Host "✅ Flutter Windows 编译完成" -ForegroundColor Green

# 4. Inno Setup 打包
Write-Host "📦 正在生成 Windows 安装包..." -ForegroundColor Cyan

# 尝试寻找 ISCC 路径 (默认 Inno Setup 6 安装路径)
$ISCC_Path = "C:\Program Files (x86)\Inno Setup 6\ISCC.exe"
if (-not (Test-Path $ISCC_Path)) {
    $ISCC_Path = "C:\Program Files\Inno Setup 6\ISCC.exe"
    if (-not (Test-Path $ISCC_Path)) {
        Write-Host "⚠️ 未在默认路径找到 Inno Setup 6 (ISCC.exe)，如果配置了环境变量将尝试直接运行。" -ForegroundColor Yellow
        $ISCC_Path = "ISCC.exe"
    }
}

# 给 Inno Setup 传参覆盖版本号
try {
    & $ISCC_Path "/DMyAppVersion=$Version" $IssPath
    if ($LASTEXITCODE -ne 0) {
        throw "ISCC Exit Code: $LASTEXITCODE"
    }
} catch {
    Write-Host "❌ Inno Setup 打包失败，请检查是否已安装 Inno Setup 6 并添加到环境变量，或者是否脚本语法错误。" -ForegroundColor Red
    exit 1
}

# 5. 复制安装包到 Output 目录
$SetupExeName = "xremby_${Version}_Setup.exe"
$BuiltExePath = "$ProjectRoot\Output\$SetupExeName"

if (Test-Path "$ProjectRoot\Output\$SetupExeName") {
    Write-Host "🎉 打包成功！产物位置: $ProjectRoot\Output\$SetupExeName" -ForegroundColor Green
} else {
    Write-Host "⚠️ 打包似乎成功，但在 Output 目录未找到预期的安装包 $SetupExeName，请检查 ISS 的 OutputDir 设置。" -ForegroundColor Yellow
}

Write-Host "流程结束。" -ForegroundColor Cyan
exit 0
