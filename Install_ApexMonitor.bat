@echo off
setlocal

set "TASK_NAME=Apex HWiNFO Monitor"
set "SOURCE_DIR=%~dp0"
set "INSTALL_DIR=C:\Scripts\ApexMonitor"
set "SCRIPT_NAME=apex_monitor.ps1"
set "DEST_SCRIPT=%INSTALL_DIR%\%SCRIPT_NAME%"

:: 1. Verify apex_monitor.ps1 exists next to installer (prevents running inside an unextracted ZIP)
if not exist "%SOURCE_DIR%%SCRIPT_NAME%" (
    echo [ERROR] Could not find "%SCRIPT_NAME%".
    echo Please extract the entire ZIP folder first, then run Install_ApexMonitor.bat.
    pause
    exit /b 1
)

:: 2. Stop any currently running instance before updating
powershell.exe -NoProfile -Command "Get-CimInstance Win32_Process -Filter \"Name='powershell.exe'\" | Where-Object { $_.CommandLine -like '*%SCRIPT_NAME%*' } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force }" >nul 2>&1

:: 3. Create C:\Scripts\ApexMonitor and copy script
if not exist "%INSTALL_DIR%" mkdir "%INSTALL_DIR%"
copy /Y "%SOURCE_DIR%%SCRIPT_NAME%" "%DEST_SCRIPT%" >nul

:: Clear Windows downloaded-file block (Mark-of-the-Web)
powershell.exe -NoProfile -Command "Get-ChildItem -Path '%INSTALL_DIR%' | Unblock-File" >nul 2>&1

echo Installing "%TASK_NAME%" to %INSTALL_DIR%...
echo.

:: 4. Register Scheduled Task (At Logon + 25s delay, Interactive User, No Admin required)
powershell.exe -NoProfile -Command ^
  "$action = New-ScheduledTaskAction -Execute 'powershell.exe' -Argument '-NoProfile -NonInteractive -WindowStyle Hidden -ExecutionPolicy RemoteSigned -File \"%DEST_SCRIPT%\"' -WorkingDirectory '%INSTALL_DIR%';" ^
  "$trigger = New-ScheduledTaskTrigger -AtLogOn -User \"$env:USERDOMAIN\$env:USERNAME\";" ^
  "$trigger.Delay = 'PT25S';" ^
  "$principal = New-ScheduledTaskPrincipal -UserId \"$env:USERDOMAIN\$env:USERNAME\" -LogonType Interactive -RunLevel Limited;" ^
  "$settings = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -ExecutionTimeLimit (New-TimeSpan -Days 0) -RestartCount 3 -RestartInterval (New-TimeSpan -Minutes 1);" ^
  "Register-ScheduledTask -TaskName '%TASK_NAME%' -Action $action -Trigger $trigger -Principal $principal -Settings $settings -Force | Out-Null"

if %errorlevel% equ 0 (
    echo [OK] Installed to %INSTALL_DIR%
    echo [OK] Registered Scheduled Task "%TASK_NAME%" (25s boot delay)
    echo Starting HWiNFO64 OLED Monitor now...
    start "" /B powershell.exe -NoProfile -NonInteractive -WindowStyle Hidden -ExecutionPolicy RemoteSigned -File "%DEST_SCRIPT%"
    echo [OK] Running silently in the background!
) else (
    echo [ERROR] Failed to register Scheduled Task.
)

pause
