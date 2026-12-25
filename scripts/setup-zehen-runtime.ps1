$ErrorActionPreference='Stop'
$root=Split-Path $PSScriptRoot -Parent
$reference=Join-Path (Split-Path $root -Parent) 'ZEHEN-Reference'
if(!(Test-Path -LiteralPath $reference)){git clone --depth 1 --filter=blob:none --sparse https://github.com/priyanshusta/ZEHEN.git $reference;if($LASTEXITCODE -ne 0){throw 'ZEHEN source clone failed'}}
if((git -C $reference rev-parse HEAD) -ne '899b060b698ad9f41f1f075b1bf82a5fb5b2648f'){throw 'Expected reviewed upstream commit is not checked out; inspect the source instead of running an unknown version.'}
$python=Join-Path $env:LOCALAPPDATA 'Programs\Python\Python314\python.exe'
if(!(Test-Path -LiteralPath $python)){throw 'Existing Python 3.14 is required.'}
& $python -m pip install --only-binary=:all: --no-cache-dir --target (Join-Path $root '.leo-zehen') opencv-contrib-python==5.0.0.93 numpy==2.5.2 pillow==12.3.0 uiautomation==2.0.29 comtypes==1.5.1 websockets==17.3 winrt-runtime==3.2.1 winrt-Windows.Foundation==3.2.1 winrt-Windows.Foundation.Collections==3.2.1 winrt-Windows.Graphics.Imaging==3.2.1 winrt-Windows.Media.Ocr==3.2.1 winrt-Windows.Storage.Streams==3.2.1
if($LASTEXITCODE -ne 0){throw 'Core desktop package setup failed'}
