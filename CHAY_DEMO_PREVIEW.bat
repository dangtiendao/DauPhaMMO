@echo off
setlocal EnableDelayedExpansion
set "PROJECT_DIR=%~dp0"
set "BIN_EXE="

if defined GODOT_EXE if exist "%GODOT_EXE%" set "BIN_EXE=%GODOT_EXE%"
if not defined BIN_EXE if exist "%LOCALAPPDATA%\Microsoft\WinGet\Packages" (
    for /f "delims=" %%I in ('dir /b /s /a:-d "%LOCALAPPDATA%\Microsoft\WinGet\Packages\Godot*_win64.exe" 2^>nul') do (
        set "CAND=%%I"
        echo !CAND! | findstr /i "_console.exe" >nul
        if errorlevel 1 if not defined BIN_EXE set "BIN_EXE=%%I"
    )
)
if not defined BIN_EXE (
    for /f "delims=" %%I in ('where godot 2^>nul') do (
        if not defined BIN_EXE set "BIN_EXE=%%I"
    )
)

if not defined BIN_EXE (
    echo [LOI] Khong tim thay Godot 4!
    pause
    exit /b 1
)

echo === KHOI DONG DAUPHAMMO DEMO PREVIEW (FULL 57 SKILL · 61 MAP · 130 QUAI · 28 DI HOA) ===
start "" "%BIN_EXE%" --path "%PROJECT_DIR%." -- --demo
exit /b 0
