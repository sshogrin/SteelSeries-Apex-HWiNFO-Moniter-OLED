@echo off
setlocal

set "TASK_NAME=Apex HWiNFO Monitor"
set "INSTALL_DIR=C:\Scripts\ApexMonitor"
set "SCRIPT_NAME=apex_monitor.ps1"

echo Uninstalling "%TASK_NAME%"...
echo.

:: 1. Stop running PowerShell monitor process
powershell.exe -NoProfile -Command "Get-CimInstance Win32_Process -Filter \"Name='powershell.exe'\" | Where-Object { $_.CommandLine -like '*%SCRIPT_NAME%*' } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force }" >nul 2>&1

:: 2. Unregister the "HWiNFO64 OLED Monitor" app card from SteelSeries GG if GG is running
powershell.exe -NoProfile -Command ^
  "$p = \"$env:ProgramData\SteelSeries\SteelSeries Engine 3\coreProps.json\";" ^
  "if (Test-Path $p) { try { $c = Get-Content $p -Raw | ConvertFrom-Json; Invoke-RestMethod -Uri \"http://$($c.address)/remove_game\" -Method Post -ContentType 'application/json' -Body '{\"game\":\"HWINFO_APEX_MON\"}' | Out-Null } catch {} }" >nul 2>&1

:: 3. Unregister the Scheduled Task
powershell.exe -NoProfile -Command "if (Get-ScheduledTask -TaskName '%TASK_NAME%' -ErrorAction SilentlyContinue) { Unregister-ScheduledTask -TaskName '%TASK_NAME%' -Confirm:$false; exit 0 } else { exit 1 }"

if %errorlevel% equ 0 (
    echo [OK] Removed Scheduled Task "%TASK_NAME%".
) else (
    echo [INFO] Scheduled Task "%TASK_NAME%" was not found.
)

:: 4. Delete C:\Scripts\ApexMonitor (leaves C:\Scripts intact if other scripts exist)
if exist "%INSTALL_DIR%" (
    rmdir /S /Q "%INSTALL_DIR%"
    echo [OK] Removed "%INSTALL_DIR%".
)

echo.
echo [OK] Uninstall complete!
pause
