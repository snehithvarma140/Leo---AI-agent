@echo off
setlocal
cd /d "%~dp0"
if not exist "node_modules\playwright-core\package.json" (
 echo Installing the lightweight browser control library...
 call npm.cmd ci --no-audit --no-fund
 if errorlevel 1 exit /b 1
)
powershell -NoProfile -Command "$u='http://127.0.0.1:4781'; try { $null=Invoke-WebRequest -UseBasicParsing -Uri $u -TimeoutSec 2 } catch { Start-Process -FilePath (Get-Command node.exe).Source -ArgumentList @('--env-file-if-exists=.env','src/server.mjs') -WorkingDirectory (Get-Location).Path -WindowStyle Hidden; $ok=$false; for($i=0;$i -lt 25;$i++){Start-Sleep -Seconds 1; try{$null=Invoke-WebRequest -UseBasicParsing -Uri $u -TimeoutSec 2;$ok=$true;break}catch{}};if(!$ok){Write-Error 'Leo server failed to start. Run npm start in this project.';exit 1} }; $edge='C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe';if(Test-Path -LiteralPath $edge){Start-Process -FilePath $edge -ArgumentList ('--app='+$u)}else{Start-Process $u}"
if errorlevel 1 pause
