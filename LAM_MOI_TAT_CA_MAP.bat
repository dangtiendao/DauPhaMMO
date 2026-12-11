@echo off
setlocal EnableDelayedExpansion
set "PROJECT_DIR=%~dp0"
set "NO_LAUNCH=0"
if /i "%~1"=="--no-launch" set "NO_LAUNCH=1"

echo ============================================================
echo   DAUPHAMMO - LAM MOI TOAN BO BAN DO VA MO DEMO PREVIEW
echo ============================================================

where python >nul 2>nul
if errorlevel 1 (
    echo [LOI] Khong tim thay Python trong PATH!
    if "%NO_LAUNCH%"=="0" pause
    exit /b 1
)

echo [1/5] Xuat ban nhap tu Walk Grid Studio (neu co)...
python -B "%PROJECT_DIR%tools\walk_grid_server.py" --promote-all
if errorlevel 1 (
    echo [LOI] Khong xuat duoc ban nhap walk_grid!
    if "%NO_LAUNCH%"=="0" pause
    exit /b 1
)

echo [2/5] Dong bo NPC, quai, prop va kiem toan toan bo 137 map...
python -B "%PROJECT_DIR%tools\audit_map_walkability.py" --fix-entities --no-images
if errorlevel 1 (
    echo [CANH BAO] Mot so map con loi walkability - kiem tra log phia tren!
)
python -B "%PROJECT_DIR%tools\walk_grid_server.py" --reload-server

echo [3/5] Bien dich lai cache anh PNG sang .godot/imported/*.ctex...
set "BIN_CONSOLE="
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
    echo [LOI] Khong tim thay Godot 4 de reimport texture!
    if "%NO_LAUNCH%"=="0" pause
    exit /b 1
)
"%BIN_CONSOLE%" --headless --editor --quit --path "%PROJECT_DIR%."
if errorlevel 1 (
    echo [LOI] Godot reimport that bai!
    if "%NO_LAUNCH%"=="0" pause
    exit /b 1
)

echo [4/5] Dong goi lai ban demo web tinh (tools\project_demo.html)...
python -B "%PROJECT_DIR%tools\rebuild_project_demo.py"
if errorlevel 1 (
    echo [LOI] Khong build duoc tools\project_demo.html!
    if "%NO_LAUNCH%"=="0" pause
    exit /b 1
)

if "%NO_LAUNCH%"=="1" (
    echo [5/5] Hoan tat lam moi ^(bo qua mo Demo vi co --no-launch^).
    exit /b 0
)

echo [5/5] Khoi dong CHAY_DEMO_PREVIEW.bat...
call "%PROJECT_DIR%CHAY_DEMO_PREVIEW.bat"
exit /b %ERRORLEVEL%
