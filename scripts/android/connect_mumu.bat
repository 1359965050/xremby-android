@echo off
chcp 65001 >nul
setlocal enabledelayedexpansion

echo ================================
echo MuMu模拟器 ADB 自动连接工具
echo ================================
echo.

:: ============================================================
:: 1. 自动搜索 ADB
:: ============================================================
set "ADB_PATH="
set /a PATH_INDEX=0

:: 常见 MuMu 安装路径（支持 64/32 位及各盘符）
set "MUMU_PATHS[0]=C:\Program Files\Netease\MuMuPlayer-12.0\shell"
set "MUMU_PATHS[1]=D:\Program Files\Netease\MuMuPlayer-12.0\shell"
set "MUMU_PATHS[2]=E:\Program Files\Netease\MuMuPlayer-12.0\shell"
set "MUMU_PATHS[3]=F:\Program Files\Netease\MuMuPlayer-12.0\shell"
set "MUMU_PATHS[4]=C:\Program Files (x86)\Netease\MuMuPlayer-12.0\shell"
set "MUMU_PATHS[5]=D:\Program Files (x86)\Netease\MuMuPlayer-12.0\shell"
set "MUMU_PATHS[6]=E:\Program Files (x86)\Netease\MuMuPlayer-12.0\shell"
set "MUMU_PATHS[7]=F:\Program Files (x86)\Netease\MuMuPlayer-12.0\shell"

echo [步骤1] 搜索 MuMu 模拟器的 ADB...

for /L %%i in (0,1,7) do (
    if exist "!MUMU_PATHS[%%i]!\adb.exe" (
        set "ADB_PATH=!MUMU_PATHS[%%i]!\adb.exe"
        echo [成功] 找到 MuMu ADB: !ADB_PATH!
        goto :adb_found
    )
)

:: 环境变量 ANDROID_SDK_ROOT
if defined ANDROID_SDK_ROOT (
    if exist "%ANDROID_SDK_ROOT%\platform-tools\adb.exe" (
        set "ADB_PATH=%ANDROID_SDK_ROOT%\platform-tools\adb.exe"
        echo [成功] 从 ANDROID_SDK_ROOT 找到 ADB: !ADB_PATH!
        goto :adb_found
    )
)

:: 环境变量 ANDROID_HOME
if defined ANDROID_HOME (
    if exist "%ANDROID_HOME%\platform-tools\adb.exe" (
        set "ADB_PATH=%ANDROID_HOME%\platform-tools\adb.exe"
        echo [成功] 从 ANDROID_HOME 找到 ADB: !ADB_PATH!
        goto :adb_found
    )
)

:: 系统 PATH
where adb.exe >nul 2>&1
if !errorlevel! equ 0 (
    for /f "delims=" %%a in ('where adb.exe 2^>nul') do (
        set "ADB_PATH=%%a"
        echo [成功] 在系统 PATH 中找到 ADB: !ADB_PATH!
        goto :adb_found
    )
)

echo [错误] 未找到 ADB 工具！
echo.
echo 请尝试以下解决方案：
echo   1. 安装 Android Studio 并配置 SDK
echo   2. 设置 ANDROID_SDK_ROOT 或 ANDROID_HOME 环境变量
echo   3. 将 adb.exe 所在目录添加到系统 PATH
echo   4. 确认 MuMu 模拟器安装路径是否在常见位置
echo.
pause
exit /b 1

:adb_found
echo.

:: ============================================================
:: 2. 重启 ADB 服务器
:: ============================================================
echo [步骤2] 重启 ADB 服务器...
"%ADB_PATH%" kill-server >nul 2>&1
timeout /t 1 /nobreak >nul
"%ADB_PATH%" start-server >nul 2>&1
timeout /t 2 /nobreak >nul
echo [成功] ADB 服务器已重启
echo.

:: ============================================================
:: 3. 连接 MuMu 模拟器
:: ============================================================
echo [步骤3] 连接 MuMu 模拟器...
set "CONNECTED=0"

:: 先尝试最常见端口
call :try_port 16384
if !CONNECTED! equ 1 goto :show_devices

call :try_port 7555
if !CONNECTED! equ 1 goto :show_devices

:: 若仍未连接，扫描多开端口范围
echo 正在扫描常见多开端口 16385-16395 ...
for /L %%p in (16385,1,16395) do (
    call :try_port %%p
    if !CONNECTED! equ 1 goto :show_devices
)

echo.
echo [错误] 无法连接到 MuMu 模拟器，请确认：
echo   - 模拟器已完全启动
echo   - 模拟器设置中已开启"开发者选项"和"USB调试"
echo   - 当前端口未被其他程序占用
echo.
pause
exit /b 1

:try_port
set "PORT=%1"
set "RESULT="
for /f "delims=" %%r in ('"%ADB_PATH%" connect 127.0.0.1:!PORT! 2^>^&1') do (
    set "RESULT=%%r"
    echo !RESULT!
)
echo !RESULT! | findstr /i /c:"connected to" >nul && set "CONNECTED=1"
echo !RESULT! | findstr /i /c:"already connected" >nul && set "CONNECTED=1"
exit /b 0

:: ============================================================
:: 4. 查看连接结果
:: ============================================================
:show_devices
echo.
echo [步骤4] 查看已连接的设备...
"%ADB_PATH%" devices -l
echo.

:: 检查是否有真正 online 的网络设备
set "ONLINE=0"
"%ADB_PATH%" devices 2>&1 | findstr /i /c:"127.0.0.1:" | findstr /i /c:"device" >nul
if !errorlevel! equ 0 set "ONLINE=1"

if !ONLINE! equ 1 (
    echo ================================
    echo 连接成功！模拟器已就绪。
    echo.
    echo 现在可以使用以下命令：
    echo   - 查看设备: "%ADB_PATH%" devices
    echo   - 安装应用: "%ADB_PATH%" install app.apk
    echo   - 运行 Flutter: flutter run
    echo ================================
) else (
    echo ================================
    echo [警告] 设备未处于 online 状态。
    echo 请检查模拟器是否已完成启动并开启 USB 调试。
    echo ================================
)
pause
exit /b 0
