$ErrorActionPreference='Stop'
[Console]::OutputEncoding=[System.Text.UTF8Encoding]::new($false)
try {
 Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
using System.Text;
public static class LeoWave {
 [DllImport("winmm.dll", CharSet=CharSet.Unicode)] public static extern int mciSendString(string command, StringBuilder result, int size, IntPtr callback);
 [DllImport("winmm.dll", CharSet=CharSet.Unicode)] public static extern bool mciGetErrorString(int code,StringBuilder message,int size);
 public static void Run(string c) {
  int e=mciSendString(c,null,0,IntPtr.Zero);
  if(e!=0){var m=new StringBuilder(256);mciGetErrorString(e,m,m.Capacity);throw new Exception(m.ToString());}
 }
}
'@
 $file=$env:LEO_VOICE_WAV
 if([string]::IsNullOrWhiteSpace($file) -or [IO.Path]::GetFileName($file) -notmatch '^leo-mic-[a-f0-9-]+\.wav$'){throw 'Invalid temporary recording file.'}
 [LeoWave]::Run('open new type waveaudio alias leomic')
 try {
  [LeoWave]::Run('set leomic time format milliseconds')
  [LeoWave]::Run('set leomic format tag pcm channels 1 samplespersec 16000 bitspersample 16 alignment 2 bytespersec 32000')
  if($env:LEO_VOICE_CAPTURE_TEST -eq '1'){@{ready=$true;recorded=$false}|ConvertTo-Json -Compress;return}
  [LeoWave]::Run('record leomic to 8000 wait')
  [LeoWave]::Run(('save leomic "'+$file+'"'))
 } finally { [LeoWave]::Run('close leomic') }
 @{ok=$true}|ConvertTo-Json -Compress
} catch { @{error=$_.Exception.Message}|ConvertTo-Json -Compress }

