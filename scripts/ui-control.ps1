$ErrorActionPreference='Stop'
[Console]::OutputEncoding=[System.Text.UTF8Encoding]::new($false)
try{
 Add-Type -AssemblyName UIAutomationClient,UIAutomationTypes
 $req=$env:LEO_UI_REQUEST|ConvertFrom-Json
 $title=[string]$req.window
 if([string]::IsNullOrWhiteSpace($title) -or $title.Length -gt 180 -or $title -match '(?i)password|credential|bank|wallet|payment|security|terminal|powershell|command prompt|registry|task manager|microsoft edge|google chrome|firefox|leo island'){throw 'Choose a specific non-sensitive desktop window. For web tasks use the isolated browser.'}
 $root=[Windows.Automation.AutomationElement]::RootElement
 $matches=@()
 foreach($proc in @(Get-Process -ErrorAction SilentlyContinue|Where-Object {$_.MainWindowTitle -eq $title -and $_.MainWindowHandle -ne 0})){try{$el=[Windows.Automation.AutomationElement]::FromHandle($proc.MainWindowHandle);if($el -and !$el.Current.IsOffscreen -and $el.Current.ProcessId -eq $proc.Id){$matches+=,$el}}catch{}}
 if($matches.Count -eq 0){foreach($w in $root.FindAll([Windows.Automation.TreeScope]::Children,[Windows.Automation.Condition]::TrueCondition)){try{if(!$w.Current.IsOffscreen -and $w.Current.Name -eq $title){$matches+=,$w}}catch{}}}
 if($matches.Count -ne 1){throw 'Exactly one visible window must match the title. List windows first.'}
 $win=$matches[0];$selectedPid=[int]$win.Current.ProcessId
 if($req.operation -eq 'focus'){$sh=New-Object -ComObject WScript.Shell;if(!$sh.AppActivate($selectedPid)){throw 'Could not focus selected window.'};@{ok=$true;title=$title;processId=$selectedPid}|ConvertTo-Json -Compress;return}
 if($req.expectedPid -and $req.expectedPid -ne $selectedPid){throw 'The selected process changed. Inspect again.'}
 $nodes=@($win)+@($win.FindAll([Windows.Automation.TreeScope]::Descendants,[Windows.Automation.Condition]::TrueCondition))
 $rows=@();$elements=@{}
 $danger='(?i)delete|remove|erase|format|reset|password|passcode|secret|credential|payment|purchase|checkout|transfer|submit|send|publish|post|sign.in|log.in|upload|install|execute|run command|terminal|powershell|security|grant|allow|accept|close|quit|sign.out|log.out|clear all'
 foreach($n in $nodes){if($rows.Count -ge 70){break};try{
  $c=$n.Current;if($c.IsOffscreen -or !$c.IsEnabled -or $c.IsPassword){continue}
  $role=$c.ControlType.ProgrammaticName.Replace('ControlType.','')
  if($role -notmatch '^(Button|MenuItem|TabItem|CheckBox|RadioButton|Edit)$'){continue}
  $name=if($role -eq 'Edit'){'Text input '+$c.AutomationId}else{[string]$c.Name}
  if(!$name.Trim() -or $name -match $danger){continue}
  if($role -eq 'Edit' -and ($c.Name+' '+$c.AutomationId) -match '(?i)password|credential|pin|otp|card|key|secret'){continue}
  $actions=@();$p=$null
  if($role -match '^(Button|MenuItem)$' -and $n.TryGetCurrentPattern([Windows.Automation.InvokePattern]::Pattern,[ref]$p)){$actions+='invoke'}
  if($role -match '^(TabItem|RadioButton)$' -and $n.TryGetCurrentPattern([Windows.Automation.SelectionItemPattern]::Pattern,[ref]$p)){$actions+='select'}
  if($role -eq 'CheckBox' -and $n.TryGetCurrentPattern([Windows.Automation.TogglePattern]::Pattern,[ref]$p)){$actions+='toggle'}
  if($role -eq 'Edit' -and $n.TryGetCurrentPattern([Windows.Automation.ValuePattern]::Pattern,[ref]$p) -and !$p.Current.IsReadOnly){$actions+='set_text'}
  if(!$actions.Count){continue}
  $rid=$n.GetRuntimeId() -join '.'
  if(!$rid -or $elements.ContainsKey($rid)){continue}
  $elements[$rid]=$n
  $rows+=@{id=$rid;role=$role;name=$name.Substring(0,[Math]::Min($name.Length,120));actions=$actions}
 }catch{}}
 if($req.operation -eq 'inspect'){@{title=$title;processId=$selectedPid;controls=$rows}|ConvertTo-Json -Depth 6 -Compress;return}
 if($req.operation -ne 'act'){throw 'Unsupported operation.'}
 $row=$rows|Where-Object {$_.id -eq [string]$req.id}|Select-Object -First 1
 if(!$row -or $req.name -ne $row.name -or $req.role -ne $row.role -or $req.action -notin $row.actions){throw 'The target changed. Action not performed.'}
 $n=$elements[[string]$req.id];$fresh=Get-Process -Id $selectedPid -ErrorAction Stop;if($fresh.MainWindowTitle -ne $title){throw 'The selected window title changed; action not performed.'}
 try {
  Add-Type -AssemblyName PresentationFramework,PresentationCore,WindowsBase
  $rect=$n.Current.BoundingRectangle
  if(!$rect.IsEmpty -and $rect.Width -gt 0 -and $rect.Height -gt 0){
   $overlay=[Windows.Window]::new();$overlay.Width=76;$overlay.Height=34;$overlay.WindowStyle='None';$overlay.AllowsTransparency=$true;$overlay.Background=[Windows.Media.Brushes]::Transparent;$overlay.Topmost=$true;$overlay.ShowActivated=$false;$overlay.ShowInTaskbar=$false;$overlay.IsHitTestVisible=$false;$overlay.Left=$rect.X+$rect.Width/2;$overlay.Top=$rect.Y+$rect.Height/2
   $label=[Windows.Controls.TextBlock]::new();$label.Text=([string][char]0x261B)+' Leo';$label.FontSize=17;$label.Foreground=[Windows.Media.Brushes]::White;$label.Background=[Windows.Media.Brushes]::Black;$overlay.Content=$label
   $timer=[Windows.Threading.DispatcherTimer]::new();$timer.Interval=[TimeSpan]::FromMilliseconds(330);$timer.Add_Tick({$timer.Stop();$overlay.Close()});$timer.Start();[void]$overlay.ShowDialog()
  }
 }catch{}
 # Re-validate the same element immediately before the requested action.
 if($n.Current.IsOffscreen -or !$n.Current.IsEnabled -or $n.Current.IsPassword){throw 'Control became unavailable.'}
 $p=$null
 switch($req.action){
  'invoke'{if(!$n.TryGetCurrentPattern([Windows.Automation.InvokePattern]::Pattern,[ref]$p)){throw 'Control no longer supports invoke.'};$p.Invoke()}
  'select'{if(!$n.TryGetCurrentPattern([Windows.Automation.SelectionItemPattern]::Pattern,[ref]$p)){throw 'Control no longer supports select.'};$p.Select()}
  'toggle'{if(!$n.TryGetCurrentPattern([Windows.Automation.TogglePattern]::Pattern,[ref]$p)){throw 'Control no longer supports toggle.'};$p.Toggle()}
  'set_text'{if($req.value.Length -gt 1000 -or !$n.TryGetCurrentPattern([Windows.Automation.ValuePattern]::Pattern,[ref]$p) -or $p.Current.IsReadOnly){throw 'Text action is unavailable or too long.'};$p.SetValue([string]$req.value)}
  default{throw 'Unsupported action.'}
 }
 @{ok=$true;title=$title;name=$row.name;action=$req.action}|ConvertTo-Json -Compress
}catch{@{error=$_.Exception.Message}|ConvertTo-Json -Compress}

