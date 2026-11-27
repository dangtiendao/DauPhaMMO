@echo off
setlocal EnableDelayedExpansion
for %%I in ("%~dp0..") do set "PROJECT_DIR=%%~fI"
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
    echo [LOI] Khong tim thay Godot 4 Console!
    exit /b 1
)

set "LIVE_PORT=24572"
set "TMP_DB=%TEMP%\dauphammo_live_test_db_%RANDOM%"
set "LIVE_SELF=%~f0"
set "LIVE_GODOT=%BIN_CONSOLE%"
set "LIVE_PROJECT=%PROJECT_DIR%"
set "LIVE_DB_DIR=%TMP_DB%"

powershell -NoProfile -ExecutionPolicy Bypass -Command "& { $raw = Get-Content -LiteralPath $env:LIVE_SELF -Raw -Encoding UTF8; $marker = '#__' + 'PS_START__'; $idx = $raw.LastIndexOf($marker); if ($idx -lt 0) { Write-Error 'Missing PowerShell payload'; exit 1 }; $code = $raw.Substring($idx + $marker.Length); & ([scriptblock]::Create($code)) }"
set "FINAL_EXIT=%ERRORLEVEL%"

if exist "%TMP_DB%" rmdir /s /q "%TMP_DB%" >nul 2>&1
exit /b %FINAL_EXIT%

#__PS_START__
$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = [System.Text.UTF8Encoding]::new($false)

$godot      = $env:LIVE_GODOT
$projectDir = $env:LIVE_PROJECT.TrimEnd('\')
$dbDir      = $env:LIVE_DB_DIR.TrimEnd('\')
$port       = [int]$env:LIVE_PORT
$clientTimeoutMs = 90000

$logDir = Join-Path $env:TEMP ("dauphammo_live_test_logs_" + $PID + "_" + (Get-Random))
New-Item -ItemType Directory -Path $dbDir -Force | Out-Null
New-Item -ItemType Directory -Path $logDir -Force | Out-Null

$srvOut = Join-Path $logDir "server.out.log"
$srvErr = Join-Path $logDir "server.err.log"
$aOut   = Join-Path $logDir "client_a.out.log"
$aErr   = Join-Path $logDir "client_a.err.log"
$bOut   = Join-Path $logDir "client_b.out.log"
$bErr   = Join-Path $logDir "client_b.err.log"
$rOut   = Join-Path $logDir "client_relogin.out.log"
$rErr   = Join-Path $logDir "client_relogin.err.log"

$srvProc = $null
$procA   = $null
$procB   = $null
$procR   = $null
$exitA   = -1
$exitB   = -1
$exitR   = -1

function Start-GodotProcess {
    param(
        [string[]]$ArgList,
        [string]$OutFile,
        [string]$ErrFile
    )
    $p = Start-Process -FilePath $godot -ArgumentList $ArgList -NoNewWindow -PassThru `
        -RedirectStandardOutput $OutFile -RedirectStandardError $ErrFile
    $null = $p.Handle
    return $p
}

function Wait-ProcessWithTimeout {
    param(
        [System.Diagnostics.Process]$Proc,
        [int]$TimeoutMs,
        [string]$Label
    )
    if ($null -eq $Proc) { return -1 }
    if (-not $Proc.WaitForExit($TimeoutMs)) {
        Write-Host "[TIMEOUT] $Label vuot qua $($TimeoutMs / 1000)s - dang dung tien trinh (PID=$($Proc.Id))..."
        try { $Proc.Kill() } catch {}
        try { $Proc.WaitForExit(3000) | Out-Null } catch {}
        return 124
    }
    $Proc.WaitForExit()
    return [int]$Proc.ExitCode
}

function Show-LogSection {
    param(
        [string]$Title,
        [string]$OutFile,
        [string]$ErrFile
    )
    Write-Host "------------------------------------------------------------"
    Write-Host "  $Title"
    Write-Host "------------------------------------------------------------"
    if (Test-Path -LiteralPath $OutFile) {
        $txt = Get-Content -LiteralPath $OutFile -Raw -ErrorAction SilentlyContinue
        if ($txt) { Write-Host $txt.TrimEnd() }
    }
    if (Test-Path -LiteralPath $ErrFile) {
        $errTxt = Get-Content -LiteralPath $ErrFile -Raw -ErrorAction SilentlyContinue
        if ($errTxt -and $errTxt.Trim().Length -gt 0) {
            Write-Host "[STDERR]"
            Write-Host $errTxt.TrimEnd()
        }
    }
}

try {
    Write-Host "============================================================"
    Write-Host "  DAUPHAMMO LIVE MULTI-PROCESS ENET TEST (PORT $port)"
    Write-Host "============================================================"
    Write-Host "  Godot   : $godot"
    Write-Host "  Project : $projectDir"
    Write-Host "  Temp DB : $dbDir"
    Write-Host ""

    # 1. Khoi dong Dedicated Server headless o nen
    Write-Host "[1/4] Dang khoi dong Dedicated Server headless (UDP/ENet port $port)..."
    $srvArgs = @(
        "--headless",
        "--path", "`"$projectDir`"",
        "--",
        "--server",
        "--port=$port",
        "--max-players=16",
        "--gm=live_a,live_b",
        "`"--db-dir=$dbDir`""
    )
    $srvProc = Start-GodotProcess -ArgList $srvArgs -OutFile $srvOut -ErrFile $srvErr
    Write-Host "      Dedicated Server PID = $($srvProc.Id)"

    # Cho ~2.5 giay cho Server mo cong
    Start-Sleep -Milliseconds 2500
    if ($srvProc.HasExited) {
        Write-Host "[LOI] Dedicated Server thoat som voi ma loi $($srvProc.ExitCode)!"
        Show-LogSection -Title "DEDICATED SERVER LOG" -OutFile $srvOut -ErrFile $srvErr
        exit 1
    }

    # 2. Chay song song Client A va Client B
    Write-Host "[2/4] Dang chay song song Client A (TieuViemLive) va Client B (HuanNhiLive)..."
    $argsA = @(
        "--headless",
        "--path", "`"$projectDir`"",
        "res://tests/mmo_smoke_test.tscn",
        "--",
        "--live-client",
        "--port=$port",
        "--role=A",
        "--auth-mode=register",
        "--user=live_a",
        "--pass=pass1234",
        "--name=TieuViemLive",
        "--say=ChaoClientB",
        "--expect-chat=ChaoClientA"
    )
    $argsB = @(
        "--headless",
        "--path", "`"$projectDir`"",
        "res://tests/mmo_smoke_test.tscn",
        "--",
        "--live-client",
        "--port=$port",
        "--role=B",
        "--auth-mode=register",
        "--user=live_b",
        "--pass=pass1234",
        "--name=HuanNhiLive",
        "--say=ChaoClientA",
        "--expect-chat=ChaoClientB"
    )

    $procA = Start-GodotProcess -ArgList $argsA -OutFile $aOut -ErrFile $aErr
    $procB = Start-GodotProcess -ArgList $argsB -OutFile $bOut -ErrFile $bErr
    Write-Host "      Client A PID = $($procA.Id) | Client B PID = $($procB.Id)"

    $exitA = Wait-ProcessWithTimeout -Proc $procA -TimeoutMs $clientTimeoutMs -Label "Client A"
    $exitB = Wait-ProcessWithTimeout -Proc $procB -TimeoutMs $clientTimeoutMs -Label "Client B"

    Show-LogSection -Title "CLIENT A LOG (EXIT_A=$exitA)" -OutFile $aOut -ErrFile $aErr
    Show-LogSection -Title "CLIENT B LOG (EXIT_B=$exitB)" -OutFile $bOut -ErrFile $bErr

    # Cho ngan de Server hoan tat xu ly disconnect & luu DB truoc khi A dang nhap lai
    Start-Sleep -Milliseconds 600

    # 3. Chay Client A_RELOGIN kiem chung persistence + Hop Thu Offline qua ENet
    Write-Host ""
    Write-Host "[3/4] Dang chay Client A_RELOGIN (kiem chung DB ben vung + Hop Thu Offline)..."
    $argsR = @(
        "--headless",
        "--path", "`"$projectDir`"",
        "res://tests/mmo_smoke_test.tscn",
        "--",
        "--live-client",
        "--port=$port",
        "--role=A_RELOGIN",
        "--auth-mode=login",
        "--user=live_a",
        "--pass=pass1234",
        "--name=TieuViemLive"
    )
    $procR = Start-GodotProcess -ArgList $argsR -OutFile $rOut -ErrFile $rErr
    Write-Host "      Client A_RELOGIN PID = $($procR.Id)"

    $exitR = Wait-ProcessWithTimeout -Proc $procR -TimeoutMs $clientTimeoutMs -Label "Client A_RELOGIN"
    Show-LogSection -Title "CLIENT A_RELOGIN LOG (EXIT_R=$exitR)" -OutFile $rOut -ErrFile $rErr
}
finally {
    # 4. Kill Dedicated Server & xoa thu muc DB tam + log tam
    Write-Host ""
    Write-Host "[4/4] Dang don dep Dedicated Server & thu muc DB tam..."
    foreach ($p in @($procA, $procB, $procR, $srvProc)) {
        if ($null -ne $p -and -not $p.HasExited) {
            try {
                Stop-Process -Id $p.Id -Force -ErrorAction SilentlyContinue
                $p.WaitForExit(3000) | Out-Null
            } catch {}
        }
    }
    if ($null -ne $srvProc) {
        Write-Host "      Da dung Dedicated Server (PID=$($srvProc.Id))."
    }
    if ($exitA -ne 0 -or $exitB -ne 0 -or $exitR -ne 0) {
        Show-LogSection -Title "DEDICATED SERVER LOG (DEBUG)" -OutFile $srvOut -ErrFile $srvErr
    }
    Start-Sleep -Milliseconds 200
    if (Test-Path -LiteralPath $dbDir) {
        Remove-Item -LiteralPath $dbDir -Recurse -Force -ErrorAction SilentlyContinue
    }
    if (Test-Path -LiteralPath $logDir) {
        Remove-Item -LiteralPath $logDir -Recurse -Force -ErrorAction SilentlyContinue
    }
}

Write-Host ""
Write-Host "============================================================"
Write-Host "  TONG KET LIVE ENET TEST"
Write-Host "  - Client A         : EXIT_A = $exitA"
Write-Host "  - Client B         : EXIT_B = $exitB"
Write-Host "  - Client A_RELOGIN : EXIT_R = $exitR"
if ($exitA -eq 0 -and $exitB -eq 0 -and $exitR -eq 0) {
    Write-Host "  => KET QUA: PASS (3/3 TIEN TRINH THANH CONG)"
    Write-Host "============================================================"
    exit 0
} else {
    Write-Host "  => KET QUA: FAIL"
    Write-Host "============================================================"
    exit 1
}
