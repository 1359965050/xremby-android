@echo off
chcp 65001 >nul
setlocal enabledelayedexpansion

echo ================================
echo Reqable CA 证书安装工具
echo ================================
echo.

set "SCRIPT_DIR=%~dp0"

:: 1. 查找证书文件：优先 .0 文件，其次 reqable-ca.crt
set "CERT_PATH="
set "CERT_FILE_NAME="

for %%f in ("%SCRIPT_DIR%*.0") do (
    set "CERT_PATH=%%f"
    for /f "delims=" %%n in ("%%~nxf") do set "CERT_FILE_NAME=%%n"
    goto :cert_found
)

set "FALLBACK=%SCRIPT_DIR%reqable-ca.crt"
if exist "%FALLBACK%" (
    set "CERT_PATH=%FALLBACK%"
    goto :cert_found
)

echo [错误] 未找到证书文件。
echo 请将 Reqable 导出的系统证书文件（如 44e61c2f.0）放在本脚本同级目录。
pause
exit /b 1

:cert_found
echo [证书文件] !CERT_PATH!

:: 2. 查找 ADB
set "ADB_PATH="

if defined ANDROID_SDK_ROOT (
    if exist "%ANDROID_SDK_ROOT%\platform-tools\adb.exe" (
        set "ADB_PATH=%ANDROID_SDK_ROOT%\platform-tools\adb.exe"
    )
)

if not defined ADB_PATH (
    if defined ANDROID_HOME (
        if exist "%ANDROID_HOME%\platform-tools\adb.exe" (
            set "ADB_PATH=%ANDROID_HOME%\platform-tools\adb.exe"
        )
    )
)

if not defined ADB_PATH (
    for /f "delims=" %%a in ('where adb.exe 2^>nul') do (
        set "ADB_PATH=%%a"
        goto :adb_found
    )
)

:adb_found
if not defined ADB_PATH (
    echo [错误] 未找到 adb.exe。
    echo 请设置 ANDROID_SDK_ROOT / ANDROID_HOME，或将 adb 加入系统 PATH。
    pause
    exit /b 1
)

echo [ADB] !ADB_PATH!

:: 3. 如果证书文件不是 <hash>.0，需要计算 hash
if not defined CERT_FILE_NAME (
    echo [提示] 证书文件不是 <hash>.0 格式，正在计算哈希...

    :: 查找 OpenSSL
    set "OPENSSL_PATH="
    set "GIT_OPENSSL=C:\Program Files\Git\usr\bin\openssl.exe"
    if exist "%GIT_OPENSSL%" set "OPENSSL_PATH=%GIT_OPENSSL%"

    if not defined OPENSSL_PATH (
        set "GIT_OPENSSL_X86=C:\Program Files (x86)\Git\usr\bin\openssl.exe"
        if exist "!GIT_OPENSSL_X86!" set "OPENSSL_PATH=!GIT_OPENSSL_X86!"
    )

    if not defined OPENSSL_PATH (
        for /f "delims=" %%a in ('where openssl.exe 2^>nul') do (
            set "OPENSSL_PATH=%%a"
            goto :openssl_found
        )
    )

    :openssl_found
    set "CERT_HASH="

    if defined OPENSSL_PATH (
        echo [OpenSSL] !OPENSSL_PATH!
        for /f "delims=" %%h in ('"!OPENSSL_PATH!" x509 -inform PEM -subject_hash_old -in "!CERT_PATH!" 2^>nul') do (
            set "CERT_HASH=%%h"
            goto :hash_done
        )
    ) else (
        echo [提示] 未找到 OpenSSL，尝试使用 PowerShell 计算证书哈希...
        set "HASH_PS=%TEMP%\calc_reqable_hash.ps1"
        (
            echo $cert = New-Object System.Security.Cryptography.X509Certificates.X509Certificate2^($env:CERT_PATH_POWERSHELL^)
            echo $raw = $cert.SubjectName.RawData
            echo $md5 = [System.Security.Cryptography.MD5]::Create^(^)
            echo $h = $md5.ComputeHash^($raw^)
            echo $v = [BitConverter]::ToUInt32^($h, 0^)
            echo Write-Host ^('{0:X8}' -f $v^)
        ) > "!HASH_PS!"
        set "CERT_PATH_POWERSHELL=!CERT_PATH!"
        for /f "delims=" %%h in ('powershell -NoProfile -Command "$env:CERT_PATH_POWERSHELL = '!CERT_PATH!'; & '!HASH_PS!'" 2^>nul') do (
            set "CERT_HASH=%%h"
        )
        del /f /q "!HASH_PS!" >nul 2>&1
    )

    :hash_done
    if "!CERT_HASH!"=="" (
        echo [错误] 无法计算证书哈希，请检查证书文件是否有效。
        pause
        exit /b 1
    )

    set "CERT_FILE_NAME=!CERT_HASH!.0"
    echo [证书哈希] !CERT_HASH!
) else (
    echo [证书哈希] !CERT_FILE_NAME!
)

set "TEMP_CERT=%TEMP%\!CERT_FILE_NAME!"
copy /y "!CERT_PATH!" "!TEMP_CERT!" >nul
if not exist "!TEMP_CERT!" (
    echo [错误] 创建临时证书文件失败。
    pause
    exit /b 1
)

:: 4. 检查设备连接
echo.
echo [步骤1] 检查设备连接...
"%ADB_PATH%" devices -l

set "HAS_DEVICE=0"
"%ADB_PATH%" devices 2>&1 | findstr /i /c:"device" | findstr /i /v /c:"offline" | findstr /i /v /c:"unauthorized" >nul
if !errorlevel! equ 0 set "HAS_DEVICE=1"

if !HAS_DEVICE! equ 0 (
    echo.
    echo [错误] 未检测到已连接的设备。
    echo 请先运行 connect_mumu.bat 连接 MuMu 模拟器。
    pause
    exit /b 1
)

:: 5. 获取 root 权限并 remount
echo.
echo [步骤2] 获取 root 权限...
"%ADB_PATH%" root
if !errorlevel! neq 0 (
    echo [警告] adb root 返回非零退出码，模拟器可能未 root 或已是 root。
)
timeout /t 2 /nobreak >nul

echo [步骤3] 重新挂载系统分区为可写...
"%ADB_PATH%" shell mount -o remount,rw /system
if !errorlevel! neq 0 (
    echo [错误] 无法重新挂载 /system 为可写，无法写入系统证书目录。
    echo 请确认模拟器已 root 且 /system 分区支持 remount。
    del /f /q "!TEMP_CERT!" >nul 2>&1
    pause
    exit /b 1
)
timeout /t 2 /nobreak >nul

echo [步骤4] 重新挂载 apex 分区为可写 (Android 14+)...
"%ADB_PATH%" shell mount -o remount,rw /apex/com.android.conscrypt >nul 2>&1
timeout /t 2 /nobreak >nul

:: 6. 推送证书到 system 目录
echo.
echo [步骤5] 安装证书到系统证书目录...
echo 源文件: !TEMP_CERT!
echo 目标: /system/etc/security/cacerts/!CERT_FILE_NAME!
"%ADB_PATH%" push "!TEMP_CERT!" /system/etc/security/cacerts/!CERT_FILE_NAME!
if !errorlevel! neq 0 (
    echo [错误] 推送证书失败。
    del /f /q "!TEMP_CERT!" >nul 2>&1
    pause
    exit /b 1
)

echo [步骤6] 设置 system 证书权限...
"%ADB_PATH%" shell chmod 644 /system/etc/security/cacerts/!CERT_FILE_NAME!
"%ADB_PATH%" shell chown root:root /system/etc/security/cacerts/!CERT_FILE_NAME!

echo [步骤7] 验证 system 证书...
"%ADB_PATH%" shell ls -l /system/etc/security/cacerts/!CERT_FILE_NAME!

:: 7. 推送证书到 apex 目录（如果存在）
set "APEX_EXISTS=0"
"%ADB_PATH%" shell ls /apex/com.android.conscrypt/cacerts >nul 2>&1
if !errorlevel! equ 0 set "APEX_EXISTS=1"

if "!APEX_EXISTS!"=="1" (
    echo.
    echo [步骤8] 安装证书到 apex 证书目录 ^(Android 14+^)...
    echo 目标: /apex/com.android.conscrypt/cacerts/!CERT_FILE_NAME!
    "%ADB_PATH%" push "!TEMP_CERT!" /apex/com.android.conscrypt/cacerts/!CERT_FILE_NAME!
    if !errorlevel! neq 0 (
        echo [警告] 推送证书到 apex 目录失败。
    ) else (
        echo [步骤9] 设置 apex 证书权限...
        "%ADB_PATH%" shell chmod 644 /apex/com.android.conscrypt/cacerts/!CERT_FILE_NAME!
        "%ADB_PATH%" shell chown root:root /apex/com.android.conscrypt/cacerts/!CERT_FILE_NAME!
        echo [步骤10] 验证 apex 证书...
        "%ADB_PATH%" shell ls -l /apex/com.android.conscrypt/cacerts/!CERT_FILE_NAME!
    )
) else (
    echo [提示] 未检测到 apex 证书目录，跳过 Android 14+ 额外安装。
)

:: 清理
del /f /q "!TEMP_CERT!" >nul 2>&1

echo.
echo ================================
echo [成功] Reqable CA 证书已安装。
echo.
echo 文件名: /system/etc/security/cacerts/!CERT_FILE_NAME!
echo.
echo 请重启 MuMu 模拟器使证书生效。
echo ================================
pause
exit /b 0
