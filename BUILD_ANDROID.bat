@echo off
setlocal EnableDelayedExpansion
set "PROJECT_DIR=%~dp0"
set "BIN_CONSOLE="
set "MODE=%~1"
if "%MODE%"=="" set "MODE=apk"

if defined GODOT_CONSOLE if exist "%GODOT_CONSOLE%" set "BIN_CONSOLE=%GODOT_CONSOLE%"
if not defined BIN_CONSOLE if defined GODOT_EXE if exist "%GODOT_EXE%" set "BIN_CONSOLE=%GODOT_EXE%"
if not defined BIN_CONSOLE if exist "%LOCALAPPDATA%\Microsoft\WinGet\Packages" (
    for /f "delims=" %%I in ('dir /b /s /a:-d "%LOCALAPPDATA%\Microsoft\WinGet\Packages\Godot*_win64_console.exe" 2^>nul') do (
        if not defined BIN_CONSOLE set "BIN_CONSOLE=%%I"
    )
)
if not defined BIN_CONSOLE (
    for /f "delims=" %%I in ('where godot 2^>nul') do (
        if not defined BIN_CONSOLE set "BIN_CONSOLE=%%I"
    )
)

if not defined BIN_CONSOLE (
    echo [LOI] Khong tim thay Godot 4 Console!
    exit /b 1
)

echo ============================================================
echo   DAUPHAMMO ANDROID BUILDER (v2.6 Cross-Play)
echo   Mode: %MODE%   (ho tro: apk / aab)
echo ============================================================
echo   Godot : %BIN_CONSOLE%

set "SDK_DIR=%ANDROID_HOME%"
if "%SDK_DIR%"=="" set "SDK_DIR=%ANDROID_SDK_ROOT%"
if "%SDK_DIR%"=="" if exist "%LOCALAPPDATA%\Android\Sdk" set "SDK_DIR=%LOCALAPPDATA%\Android\Sdk"
if not exist "%SDK_DIR%" (
    echo [CANH BAO] Chua tim thay Android SDK ^(ANDROID_HOME hoac LOCALAPPDATA\Android\Sdk^).
    echo            Hay cai Android Studio hoac Android Command-Line Tools roi thiet lap trong Godot:
    echo            Editor -^> Editor Settings -^> Export -^> Android -^> Android SDK Path
    exit /b 2
)
echo   SDK   : %SDK_DIR%

set "TPL_OK=0"
for /f "delims=" %%T in ('dir /b /s "%APPDATA%\Godot\export_templates\android_*.apk" 2^>nul') do (
    set "TPL_OK=1"
)
if "%TPL_OK%"=="0" (
    echo [CANH BAO] Chua co Godot Android Export Templates trong APPDATA\Godot\export_templates!
    echo            Hay mo Godot Editor -^> Editor -^> Manage Export Templates -^> Download and Install.
    exit /b 3
)

if not exist "%PROJECT_DIR%builds\android" mkdir "%PROJECT_DIR%builds\android"

if /i "%MODE%"=="aab" (
    echo [BUILD] Dang xuat Android App Bundle ^(Google Play AAB^)...
    "%BIN_CONSOLE%" --headless --path "%PROJECT_DIR%." --export-release "Android Client (Google Play AAB)" "builds/android/DauPhaMMO_PlayStore.aab"
    exit /b %ERRORLEVEL%
) else (
    echo [BUILD] Dang xuat Android APK ^(Direct / Debug-Signed^)...
    "%BIN_CONSOLE%" --headless --path "%PROJECT_DIR%." --export-debug "Android Client (APK Direct)" "builds/android/DauPhaMMO_Android.apk"
    exit /b %ERRORLEVEL%
)
