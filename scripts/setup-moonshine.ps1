$ErrorActionPreference='Stop'
$root=Split-Path $PSScriptRoot -Parent
$voice=Join-Path $root '.leo-voice'
$python=Join-Path $env:LOCALAPPDATA 'Programs\Python\Python314\python.exe'
if(!(Test-Path -LiteralPath $python)){throw 'Python 3.14 is required for this setup script.'}
New-Item -ItemType Directory -Path $voice -Force|Out-Null
& $python -m pip install --only-binary=:all: --no-cache-dir --target (Join-Path $voice 'packages') sherpa-onnx==2.0.4
if($LASTEXITCODE -ne 0){throw 'Speech library setup failed'}
$archive=Join-Path $voice 'moonshine.tar.bz2'
$url='https://github.com/k2-fsa/sherpa-onnx/releases/download/asr-models/sherpa-onnx-moonshine-base-en-quantized-2026-02-27.tar.bz2'
Invoke-WebRequest -UseBasicParsing -Uri $url -OutFile $archive -TimeoutSec 180
if((Get-FileHash -LiteralPath $archive -Algorithm SHA256).Hash.ToLowerInvariant() -ne '43232c1d13013d37317163baec3135bd771a186a4356f28c889bab453bb0e891'){throw 'Model checksum mismatch'}
$code=@"
import sys,tarfile,pathlib,shutil
out=pathlib.Path(sys.argv[2]); out.mkdir(exist_ok=True)
with tarfile.open(sys.argv[1], 'r:bz2') as t:
 for name in ('encoder_model.ort','decoder_model_merged.ort','tokens.txt'):
  matches=[m for m in t.getmembers() if m.isfile() and pathlib.PurePosixPath(m.name).name==name]
  if len(matches)!=1 or matches[0].size>200_000_000: raise RuntimeError('Unexpected model file '+name)
  with t.extractfile(matches[0]) as src, (out/name).open('wb') as dst: shutil.copyfileobj(src,dst)
"@
& $python -c $code $archive (Join-Path $voice 'model')
if($LASTEXITCODE -ne 0){throw 'Model extraction failed'}
Remove-Item -LiteralPath $archive
& $python (Join-Path $root 'scripts\moonshine.py') --self-test
