@echo off
setlocal
set "PROJECT_DIR=%~dp0"
set "DEMO_HTML=%PROJECT_DIR%tools\project_demo.html"

if /i "%~1"=="--rebuild" (
    python -B "%PROJECT_DIR%tools\rebuild_project_demo.py"
    if errorlevel 1 (
        pause
        exit /b 1
    )
) else if not exist "%DEMO_HTML%" (
    python -B "%PROJECT_DIR%tools\rebuild_project_demo.py"
    if errorlevel 1 (
        pause
        exit /b 1
    )
)

start "" "%DEMO_HTML%"
exit /b 0
