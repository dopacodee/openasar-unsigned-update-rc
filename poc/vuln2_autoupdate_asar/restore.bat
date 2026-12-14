@echo off
set TARGET=%LOCALAPPDATA%\DiscordCanary\app-1.0.1424\resources\app.asar

if exist "%TARGET%.bak" (
    copy /y "%TARGET%.bak" "%TARGET%" >nul
    echo [+] restored
) else (
    echo [-] no backup found
)
