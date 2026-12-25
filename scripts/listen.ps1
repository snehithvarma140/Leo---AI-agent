$ErrorActionPreference='Stop'
[Console]::OutputEncoding=[System.Text.UTF8Encoding]::new($false)
try {
 Add-Type -AssemblyName System.Speech
 $installed=[System.Speech.Recognition.SpeechRecognitionEngine]::InstalledRecognizers()
 if($installed.Count -eq 0){throw 'No offline Windows speech recognizer is installed.'}
 $culture=$installed[0].Culture
 $engine=[System.Speech.Recognition.SpeechRecognitionEngine]::new($culture)
 try {
  $engine.SetInputToDefaultAudioDevice()
  $choices=[System.Speech.Recognition.Choices]::new()
  $choices.Add([string[]]@('open chrome','open google chrome','open edge','open youtube','open github','open wikipedia','open google','open notepad','open calculator','open file explorer','open downloads','open documents','open desktop','open visual studio code','list windows','list files','hello leo','stop','pause','resume'))
  $builder=[System.Speech.Recognition.GrammarBuilder]::new();$builder.Culture=$culture;$builder.Append($choices)
  $command=[System.Speech.Recognition.Grammar]::new($builder);$command.Name='Leo commands';$command.Weight=1
  $dictation=[System.Speech.Recognition.DictationGrammar]::new();$dictation.Name='Natural speech';$dictation.Weight=0.8
  $engine.LoadGrammar($command);$engine.LoadGrammar($dictation)
  if($env:LEO_VOICE_SELF_TEST -eq '1'){@{ok=$true;language=$culture.Name;grammars=@($engine.Grammars|ForEach-Object{$_.Name})}|ConvertTo-Json -Compress;return}
  $engine.InitialSilenceTimeout=[TimeSpan]::FromSeconds(12)
  $engine.BabbleTimeout=[TimeSpan]::FromSeconds(8)
  $engine.EndSilenceTimeout=[TimeSpan]::FromMilliseconds(850)
  $engine.EndSilenceTimeoutAmbiguous=[TimeSpan]::FromMilliseconds(1200)
  $result=$engine.Recognize([TimeSpan]::FromSeconds(15))
  if($null -eq $result -or [string]::IsNullOrWhiteSpace($result.Text)){throw 'Nothing recognized. Check microphone privacy permission and speak after the Mic lights up.'}
  $alts=@($result.Alternates|Select-Object -First 3|ForEach-Object{@{text=$_.Text;confidence=$_.Confidence}})
  @{text=$result.Text;confidence=$result.Confidence;language=$culture.Name;grammar=$result.Grammar.Name;alternates=$alts} | ConvertTo-Json -Depth 4 -Compress
 } finally {$engine.Dispose()}
} catch {
 @{error=$_.Exception.Message} | ConvertTo-Json -Compress
}
