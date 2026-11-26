@echo off
chcp 65001 >nul
setlocal enabledelayedexpansion

echo ================================
echo ADB 快捷工具 - MuMu 模拟器
echo ================================
echo.

:: ============================================================
:: 1. 自动查找 adb.exe（按优先级）
:: ============================================================
set "ADB_PATH="

:: 优先级1: ANDROID_SDK_ROOT 环境变量
if defined ANDROID_SDK_ROOT (
    if exist "%ANDROID_SDK_ROOT%\platform-tools\adb.exe" (
        set "ADB_PATH=%ANDROID_SDK_ROOT%\platform-tools\adb.exe"
    )
)

:: 优先级2: ANDROID_HOME 环境变量
if not defined ADB_PATH (
    if defined ANDROID_HOME (
        if exist "%ANDROID_HOME%\platform-tools\adb.exe" (
            set "ADB_PATH=%ANDROID_HOME%\platform-tools\adb.exe"
        )
    )
)

:: 优先级3: 系统 PATH
if not defined ADB_PATH (
    for /f "delims=" %%a in ('where adb.exe 2^>nul') do (
        set "ADB_PATH=%%a"
        goto :adb_found
    )
)

:adb_found
if not defined ADB_PATH (
    echo [错误] 未找到 adb.exe。
    echo.
    echo 请尝试以下方式之一：
    echo   1. 设置 ANDROID_SDK_ROOT 或 ANDROID_HOME 环境变量
    echo   2. 将 adb.exe 所在目录加入系统 PATH
    echo.
    pause
    exit /b 1
)

echo [ADB] !ADB_PATH!
echo.

:: ============================================================
:: 2. 无参数时显示帮助信息
:: ============================================================
if "%1"=="" (
    echo 使用方法:
    echo   adb_connect.bat devices      - 查看已连接设备
    echo   adb_connect.bat connect      - 连接 MuMu 模拟器
    echo   adb_connect.bat disconnect   - 断开所有 ADB 连接
    echo   adb_connect.bat restart      - 重启 ADB 服务
    echo   adb_connect.bat shell        - 进入设备 shell
    echo   adb_connect.bat install [选项] [apk路径] - 安装 APK
    echo   adb_connect.bat [adb命令]    - 其他 adb 命令透传
    echo.
    echo 当前已连接的设备:
    "%ADB_PATH%" devices -l
    goto :end
)

:: ============================================================
:: 3. 命令分发
:: ============================================================
if /i "%1"=="devices" (
    "%ADB_PATH%" devices -l
    goto :end
)

if /i "%1"=="connect" (
    echo 正在连接 MuMu 模拟器...
    set "CONNECT_OK=0"
    call :try_connect 127.0.0.1:16384
    if !CONNECT_OK! neq 1 call :try_connect 127.0.0.1:7555
    if !CONNECT_OK! neq 1 (
        echo.
        echo [错误] 无法连接 MuMu 模拟器，请确认：
        echo   - 模拟器已启动
        echo   - 开发者选项 / USB 调试已开启
        echo   - 当前端口未被占用
    )
    echo.
    "%ADB_PATH%" devices -l
    goto :end
)

if /i "%1"=="disconnect" (
    echo 正在断开所有 ADB 连接...
    "%ADB_PATH%" disconnect
    goto :end
)

if /i "%1"=="restart" (
    echo 正在重启 ADB 服务器...
    "%ADB_PATH%" kill-server
    timeout /t 1 /nobreak >nul
    "%ADB_PATH%" start-server
    timeout /t 2 /nobreak >nul
    echo [成功] ADB 服务器已重启
    goto :end
)

if /i "%1"=="shell" (
    "%ADB_PATH%" shell
    goto :end
)

if /i "%1"=="install" (
    if "%2"=="" (
        echo 错误: 请指定 APK 文件路径
        echo 用法: adb_connect.bat install [-r] [-d] [apk路径]
        goto :end
    )
    :: 收集 install 之后的参数
    set "INSTALL_ARGS="
    :install_args_loop
    shift
    if not "%1"=="" (
        set "INSTALL_ARGS=!INSTALL_ARGS! %1"
        goto :install_args_loop
    )
    echo 正在安装 !INSTALL_ARGS!...
    "%ADB_PATH%" install !INSTALL_ARGS!
    goto :end
)

:: 其他所有命令直接透传给 ADB
"%ADB_PATH%" %*
goto :end

:: ============================================================
:: 子程序: 尝试连接指定地址
:: ============================================================
:try_connect
set "CONNECT_OK=0"
for /f "delims=" %%r in ('"%ADB_PATH%" connect %1 2^>^&1') do (
    echo %%r
    echo %%r | findstr /i /c:"connected to" >nul && set "CONNECT_OK=1"
    echo %%r | findstr /i /c:"already connected" >nul && set "CONNECT_OK=1"
)
exit /b 0

:end
endlocal
