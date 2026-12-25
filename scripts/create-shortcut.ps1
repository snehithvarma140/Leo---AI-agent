# Generates the app icon from simple vector shapes and installs/updates its own shortcut.
$ErrorActionPreference='Stop'
$root=Split-Path $PSScriptRoot -Parent
if(!(Test-Path -LiteralPath (Join-Path $root 'Start-Leo.cmd'))) {throw 'Start-Leo.cmd is missing.'}
Add-Type -AssemblyName System.Drawing
$bmp=New-Object Drawing.Bitmap 64,64
$g=[Drawing.Graphics]::FromImage($bmp)
$g.SmoothingMode=[Drawing.Drawing2D.SmoothingMode]::AntiAlias
$g.Clear([Drawing.Color]::FromArgb(30,30,30))
$pen=New-Object Drawing.Pen ([Drawing.Color]::FromArgb(190,190,190)),2.5
$letter=New-Object Drawing.Pen ([Drawing.Color]::FromArgb(255,255,255)),5.5
$letter.StartCap=[Drawing.Drawing2D.LineCap]::Round
$letter.EndCap=[Drawing.Drawing2D.LineCap]::Round
$g.DrawEllipse($pen,13,13,38,38)
$g.DrawLines($letter,[Drawing.Point[]]@([Drawing.Point]::new(25,19),[Drawing.Point]::new(25,44),[Drawing.Point]::new(42,44)))
$brush=New-Object Drawing.SolidBrush ([Drawing.Color]::FromArgb(190,190,190))
$g.FillEllipse($brush,42,14,8,8)
$icon=[Drawing.Icon]::FromHandle($bmp.GetHicon())
$iconPath=Join-Path $root 'leo.ico'
$stream=[IO.File]::Open($iconPath,[IO.FileMode]::Create)
try{$icon.Save($stream)}finally{$stream.Dispose();$g.Dispose();$bmp.Dispose();$pen.Dispose();$letter.Dispose();$brush.Dispose()}
$desktop=[Environment]::GetFolderPath('Desktop')
$shortcut=Join-Path $desktop 'Leo AI Agent.lnk'
$ws=New-Object -ComObject WScript.Shell
$link=$ws.CreateShortcut($shortcut)
$previous=Join-Path $root 'Start-Leo.cmd'
$target=(Get-Command powershell.exe).Source
if((Test-Path -LiteralPath $shortcut) -and $link.TargetPath -and $link.TargetPath -ne $previous -and ($link.TargetPath -ne $target -or $link.Arguments -notmatch 'scripts\\launch\.ps1')){throw 'A different shortcut has that name; refusing to overwrite.'}
$link.TargetPath=$target
$link.Arguments='-NoProfile -STA -WindowStyle Hidden -Command "& ([scriptblock]::Create([IO.File]::ReadAllText((Join-Path (Get-Location).Path ''scripts\launch.ps1''))))"'
$link.WorkingDirectory=$root
$link.Description='Open the Leo AI Agent compact command panel'
$link.IconLocation=$iconPath+',0'
$link.Save()
Write-Output "Desktop shortcut created with the Leo icon."
