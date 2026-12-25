$ErrorActionPreference='Stop'
[Console]::OutputEncoding=[System.Text.UTF8Encoding]::new($false)
try {
 Add-Type -AssemblyName UIAutomationClient,UIAutomationTypes
 $root=[Windows.Automation.AutomationElement]::RootElement
 $visible=$root.FindAll([Windows.Automation.TreeScope]::Children,[Windows.Automation.Condition]::TrueCondition)
 $windows=@(Get-Process -ErrorAction SilentlyContinue|Where-Object {$_.MainWindowHandle -ne 0 -and $_.MainWindowTitle}|ForEach-Object{$_.MainWindowTitle});$matches=@()
 foreach($w in $visible){try{if($w.Current.IsOffscreen -or [string]::IsNullOrWhiteSpace($w.Current.Name)){continue};$windows+=$w.Current.Name;if($env:LEO_WINDOW_QUERY -and $w.Current.Name -eq $env:LEO_WINDOW_QUERY){$matches+=,$w}}catch{}}
 if(!$env:LEO_WINDOW_QUERY){@{windows=@($windows|Select-Object -Unique -First 30)}|ConvertTo-Json -Compress;return}
 if($matches.Count -ne 1){$matches=@();foreach($proc in @(Get-Process -ErrorAction SilentlyContinue|Where-Object {$_.MainWindowTitle -eq $env:LEO_WINDOW_QUERY -and $_.MainWindowHandle -ne 0})){try{$candidate=[Windows.Automation.AutomationElement]::FromHandle($proc.MainWindowHandle);if($candidate -and !$candidate.Current.IsOffscreen -and $candidate.Current.ProcessId -eq $proc.Id){$matches+=,$candidate}}catch{}}};if($matches.Count -ne 1){throw 'Window title must match one visible window exactly. Run list windows first.'}
 $window=$matches[0];$nodes=$window.FindAll([Windows.Automation.TreeScope]::Descendants,[Windows.Automation.Condition]::TrueCondition)
 $rows=@()
 foreach($n in $nodes){if($rows.Count -ge 80){break};try{if($n.Current.IsOffscreen -or $n.Current.IsPassword -or [string]::IsNullOrWhiteSpace($n.Current.Name)){continue};$kind=$n.Current.ControlType.ProgrammaticName;if($kind -notmatch 'Button|MenuItem|TabItem|ComboBox|CheckBox|RadioButton|Hyperlink|Edit|ListItem'){continue};if($kind -match 'Edit'){$title='Text input'}else{$title=$n.Current.Name};$rows+=@{role=$kind;name=$title}}catch{}}
 @{window=$env:LEO_WINDOW_QUERY;controls=$rows}|ConvertTo-Json -Depth 5 -Compress
}catch{@{error=$_.Exception.Message}|ConvertTo-Json -Compress}
