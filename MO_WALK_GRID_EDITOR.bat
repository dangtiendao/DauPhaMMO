@echo off
setlocal
set "PROJECT_DIR=%~dp0"
set "PORT=8765"

where python >nul 2>nul
if errorlevel 1 (
    echo [LOI] Khong tim thay Python trong PATH!
    pause
    exit /b 1
)

powershell -NoProfile -Command "try { $c = New-Object Net.Sockets.TcpClient('127.0.0.1', %PORT%); $c.Close(); exit 0 } catch { exit 1 }"
if errorlevel 1 (
    echo [WalkGridStudio] Dang khoi dong server tai http://127.0.0.1:%PORT%/ ...
    start "WalkGridStudioServer" /MIN cmd /c "cd /d ""%PROJECT_DIR%"" && python -B tools\walk_grid_server.py --port %PORT%"
    powershell -NoProfile -Command "for($i=0;$i -lt 30;$i++){try{$c=New-Object Net.Sockets.TcpClient('127.0.0.1',%PORT%);$c.Close();exit 0}catch{Start-Sleep -Milliseconds 200}};exit 1"
    if errorlevel 1 (
        echo [LOI] Khong khoi dong duoc WalkGridStudio server!
        pause
        exit /b 1
    )
)

echo [WalkGridStudio] Dang mo http://127.0.0.1:%PORT%/ ...
start "" "http://127.0.0.1:%PORT%/"
exit /b 0
