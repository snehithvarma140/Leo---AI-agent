@echo off
setlocal
cd /d "%~dp0"
if not exist "node_modules\playwright-core\package.json" (
 call npm.cmd ci --no-audit --no-fund
 if errorlevel 1 exit /b 1
)
powershell.exe -NoProfile -STA -Command "& ([scriptblock]::Create([IO.File]::ReadAllText((Join-Path (Get-Location).Path 'scripts\launch.ps1'))))"
