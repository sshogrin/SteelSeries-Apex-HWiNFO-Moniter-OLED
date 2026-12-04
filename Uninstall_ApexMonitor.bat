@echo off
setlocal

set "TASK_NAME=Apex HWiNFO Monitor"
set "SCRIPT_NAME=apex_hwinfo.ps1"

echo Uninstalling "%TASK_NAME%"...
echo.

:: 1. Stop running PowerShell monitor process
powershell.exe -NoProfile -Command "Get-CimInstance Win32_Process -Filter \"Name='powershell.exe'\" | Where-Object { $_.CommandLine -like '*%SCRIPT_NAME%*' } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force }" >nul 2>&1

:: 2. Unregister the "HWiNFO64 OLED Monitor" app card from SteelSeries GG if GG is running
powershell.exe -NoProfile -Command ^
  "$p = \"$env:ProgramData\SteelSeries\SteelSeries Engine 3\coreProps.json\";" ^
  "if (Test-Path $p) { try { $c = Get-Content $p -Raw | ConvertFrom-Json; Invoke-RestMethod -Uri \"http://$($c.address)/remove_game\" -Method Post -ContentType 'application/json' -Body '{\"game\":\"HWINFO_APEX_MON\"}' | Out-Null } catch {} }" >nul 2>&1

:: 3. Remove Scheduled Task via schtasks.exe
schtasks /Delete /TN "%TASK_NAME%" /F >nul 2>&1
if %errorlevel% equ 0 (
    echo [OK] Removed Scheduled Task "%TASK_NAME%".
) else (
    echo [INFO] Scheduled Task "%TASK_NAME%" was not found.
)

:: 4. Switch working directory to %TEMP% so this .bat can delete its own folder cleanly
cd /d "%TEMP%"

if exist "C:\Scripts\ApexMonitor" (
    rmdir /S /Q "C:\Scripts\ApexMonitor" >nul 2>&1
    echo [OK] Removed "C:\Scripts\ApexMonitor".
)
if exist "%LOCALAPPDATA%\ApexMonitor" (
    rmdir /S /Q "%LOCALAPPDATA%\ApexMonitor" >nul 2>&1
    echo [OK] Removed "%LOCALAPPDATA%\ApexMonitor".
)

echo.
echo [OK] Uninstall complete!
pause
