$ErrorActionPreference='Stop'
$root=(Get-Location).Path
$mutex=[Threading.Mutex]::new($false,'Local\LeoIsland-v1')
if(!$mutex.WaitOne(0)){return}
try{
 if(!(Test-Path -LiteralPath (Join-Path $root 'scripts\island.ps1'))){throw 'Leo project files are missing.'}
 if(!(Test-Path -LiteralPath (Join-Path $root 'node_modules\playwright-core\package.json'))){throw 'Install dependencies by running npm ci in the Leo project.'}
 $base='http://127.0.0.1:4781';$ok=$false
 try{$null=Invoke-WebRequest -UseBasicParsing -Uri "$base/api/bootstrap" -TimeoutSec 3;$ok=$true}catch{}
 if(!$ok){Start-Process -FilePath (Get-Command node.exe).Source -ArgumentList @('--env-file-if-exists=.env','src/server.mjs') -WorkingDirectory $root -WindowStyle Hidden
 for($i=0;$i -lt 25;$i++){Start-Sleep -Seconds 1;try{$null=Invoke-WebRequest -UseBasicParsing -Uri "$base/api/bootstrap" -TimeoutSec 2;$ok=$true;break}catch{}}}
 if(!$ok){throw 'Leo server failed to start.'}
 $source=[IO.File]::ReadAllText((Join-Path $root 'scripts\island.ps1'))
 & ([scriptblock]::Create($source))
}catch{Add-Type -AssemblyName PresentationFramework;[void][Windows.MessageBox]::Show($_.Exception.Message,'Leo')}
finally{$mutex.ReleaseMutex();$mutex.Dispose()}
