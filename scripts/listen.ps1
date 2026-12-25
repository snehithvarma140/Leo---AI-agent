$ErrorActionPreference='Stop'
[Console]::OutputEncoding=[System.Text.UTF8Encoding]::new($false)
try {
 Add-Type -AssemblyName System.Speech
 $installed=[System.Speech.Recognition.SpeechRecognitionEngine]::InstalledRecognizers()
 if($installed.Count -eq 0) { throw 'No offline Windows speech recognizer is installed.' }
 $culture=$installed[0].Culture
 $engine=[System.Speech.Recognition.SpeechRecognitionEngine]::new($culture)
 try {
  $engine.SetInputToDefaultAudioDevice()
  $engine.LoadGrammar(([System.Speech.Recognition.DictationGrammar]::new()))
  $engine.InitialSilenceTimeout=[TimeSpan]::FromSeconds(8)
  $engine.BabbleTimeout=[TimeSpan]::FromSeconds(5)
  $engine.EndSilenceTimeout=[TimeSpan]::FromSeconds(1)
  $result=$engine.Recognize([TimeSpan]::FromSeconds(12))
  if($null -eq $result -or $result.Confidence -lt 0.25){ throw 'No clear speech detected. Try again or type the command.' }
  @{text=$result.Text;confidence=$result.Confidence;language=$culture.Name} | ConvertTo-Json -Compress
 } finally {$engine.Dispose()}
} catch {
 @{error=$_.Exception.Message} | ConvertTo-Json -Compress
}
