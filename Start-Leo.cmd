@echo off
setlocal
cd /d "%~dp0"
if not exist "node_modules\playwright-core\package.json" (
 echo Installing the lightweight browser control library...
 call npm.cmd ci --no-audit --no-fund
 if errorlevel 1 exit /b 1
)
start "Leo AI Agent Server" /min cmd /k "npm.cmd start"
timeout /t 2 /nobreak >nul
if exist "%ProgramFiles(x86)%\Microsoft\Edge\Application\msedge.exe" (
 start "" "%ProgramFiles(x86)%\Microsoft\Edge\Application\msedge.exe" --app=http://127.0.0.1:4781
) else (
 start "" http://127.0.0.1:4781
)
