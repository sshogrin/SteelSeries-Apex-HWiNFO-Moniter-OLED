@echo off
setlocal

set "TASK_NAME=Apex HWiNFO Monitor"
set "SOURCE_DIR=%~dp0"
set "SCRIPT_NAME=apex_hwinfo.ps1"
set "INSTALL_DIR=C:\Scripts\ApexMonitor"

:: 1. Verify apex_hwinfo.ps1 exists next to installer
if not exist "%SOURCE_DIR%%SCRIPT_NAME%" (
    echo [ERROR] Could not find "%SCRIPT_NAME%".
    echo Please extract the entire ZIP folder first, then run Install_ApexMonitor.bat.
    pause
    exit /b 1
)

:: 2. Try creating C:\Scripts\ApexMonitor; fall back to %LOCALAPPDATA%\ApexMonitor if C:\ root is locked
if not exist "%INSTALL_DIR%" mkdir "%INSTALL_DIR%" >nul 2>&1
if not exist "%INSTALL_DIR%" (
    set "INSTALL_DIR=%LOCALAPPDATA%\ApexMonitor"
    if not exist "%LOCALAPPDATA%\ApexMonitor" mkdir "%LOCALAPPDATA%\ApexMonitor" >nul 2>&1
)

set "DEST_SCRIPT=%INSTALL_DIR%\%SCRIPT_NAME%"

:: 3. Stop any currently running instance before updating
powershell.exe -NoProfile -Command "Get-CimInstance Win32_Process -Filter \"Name='powershell.exe'\" | Where-Object { $_.CommandLine -like '*%SCRIPT_NAME%*' } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force }" >nul 2>&1

:: 4. Copy script and installer/uninstaller .bat files into the install folder
copy /Y "%SOURCE_DIR%%SCRIPT_NAME%" "%DEST_SCRIPT%" >nul
if not exist "%DEST_SCRIPT%" (
    echo [ERROR] Could not copy "%SCRIPT_NAME%" to "%INSTALL_DIR%".
    pause
    exit /b 1
)

if /I not "%SOURCE_DIR%"=="%INSTALL_DIR%\" (
    if exist "%SOURCE_DIR%Install_ApexMonitor.bat" copy /Y "%SOURCE_DIR%Install_ApexMonitor.bat" "%INSTALL_DIR%\Install_ApexMonitor.bat" >nul
    if exist "%SOURCE_DIR%Uninstall_ApexMonitor.bat" copy /Y "%SOURCE_DIR%Uninstall_ApexMonitor.bat" "%INSTALL_DIR%\Uninstall_ApexMonitor.bat" >nul
)

:: Clear Windows downloaded-file block (Mark-of-the-Web) on all copied files
powershell.exe -NoProfile -Command "Get-ChildItem -Path '%INSTALL_DIR%' | Unblock-File" >nul 2>&1

echo Installing "%TASK_NAME%" to %INSTALL_DIR%...
echo.

:: 5. Register Scheduled Task via schtasks.exe (works without Admin & avoids permission errors)
schtasks /Delete /TN "%TASK_NAME%" /F >nul 2>&1
schtasks /Create ^
  /TN "%TASK_NAME%" ^
  /TR "powershell.exe -NoProfile -NonInteractive -WindowStyle Hidden -ExecutionPolicy RemoteSigned -File \"%DEST_SCRIPT%\"" ^
  /SC ONLOGON ^
  /DELAY 0000:25 ^
  /RU "%USERDOMAIN%\%USERNAME%" ^
  /IT ^
  /RL LIMITED ^
  /F

if %errorlevel% equ 0 (
    echo.
    echo [OK] Installed files to %INSTALL_DIR%
    echo [OK] Registered Scheduled Task "%TASK_NAME%" (25s boot delay)
    echo Starting HWiNFO64 OLED Monitor now...
    start "" /B powershell.exe -NoProfile -NonInteractive -WindowStyle Hidden -ExecutionPolicy RemoteSigned -File "%DEST_SCRIPT%"
    echo [OK] Running silently in the background!
) else (
    echo.
    echo [ERROR] Failed to register Scheduled Task.
)

pause
