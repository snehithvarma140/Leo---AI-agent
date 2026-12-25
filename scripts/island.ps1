param([switch]$SmokeTest)
$ErrorActionPreference='Stop'
Add-Type -AssemblyName PresentationFramework,PresentationCore,WindowsBase,System.Net.Http
$base='http://127.0.0.1:4781'
$script:client=[System.Net.Http.HttpClient]::new()
$script:client.BaseAddress=[Uri]($base+'/')
$script:client.Timeout=[TimeSpan]::FromSeconds(50)
$script:client.DefaultRequestHeaders.Add('Origin',$base)
$script:boot=$script:client.GetStringAsync('api/bootstrap').GetAwaiter().GetResult()|ConvertFrom-Json
$script:client.DefaultRequestHeaders.Add('x-leo-token',[string]$script:boot.token)
$script:jobs=@{};$script:state='idle';$script:showResultOnChange=$false;$script:listening=$false;$script:isExpanded=$false;$script:lastOutput='';$script:approvalId=''
$xaml=@'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml" Title="Leo Island" Width="620" SizeToContent="Height" ResizeMode="NoResize" WindowStyle="None" AllowsTransparency="True" Background="Transparent" Topmost="True" ShowInTaskbar="True" WindowStartupLocation="Manual" FontFamily="Segoe UI">
 <Window.Resources>
  <Style TargetType="Button"><Setter Property="Foreground" Value="#FFFFFF"/><Setter Property="Background" Value="#32FFFFFF"/><Setter Property="BorderThickness" Value="0"/><Setter Property="Padding" Value="6,2"/><Setter Property="Height" Value="31"/><Setter Property="Margin" Value="2,0"/><Setter Property="Cursor" Value="Hand"/><Setter Property="Template"><Setter.Value><ControlTemplate TargetType="Button"><Border x:Name="B" Background="{TemplateBinding Background}" BorderBrush="#55FFFFFF" BorderThickness="1" CornerRadius="14" Padding="{TemplateBinding Padding}"><Grid><Border Height="12" VerticalAlignment="Top" CornerRadius="10" IsHitTestVisible="False"><Border.Background><LinearGradientBrush StartPoint="0,0" EndPoint="0,1"><GradientStop Color="#45FFFFFF" Offset="0"/><GradientStop Color="#00FFFFFF" Offset="1"/></LinearGradientBrush></Border.Background></Border><ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/></Grid></Border><ControlTemplate.Triggers><Trigger Property="IsMouseOver" Value="True"><Setter TargetName="B" Property="Background" Value="#70FFFFFF"/></Trigger><Trigger Property="IsEnabled" Value="False"><Setter TargetName="B" Property="Opacity" Value="0.38"/></Trigger></ControlTemplate.Triggers></ControlTemplate></Setter.Value></Setter></Style>
  <Style TargetType="TextBox"><Setter Property="Background" Value="#251F1F1F"/><Setter Property="Foreground" Value="#F5F5F5"/><Setter Property="BorderBrush" Value="#46FFFFFF"/><Setter Property="Padding" Value="6"/><Setter Property="VerticalContentAlignment" Value="Center"/><Setter Property="CaretBrush" Value="White"/></Style>
  <Style TargetType="TextBlock"><Setter Property="Foreground" Value="#E4E4E4"/></Style>
  <Style TargetType="CheckBox"><Setter Property="Foreground" Value="#D7E2DB"/><Setter Property="Margin" Value="0,5"/></Style>
 </Window.Resources>
 <Border BorderThickness="1" CornerRadius="26" Padding="10,8"><Border.Background><LinearGradientBrush StartPoint="0,0" EndPoint="0.8,1"><GradientStop Color="#EE373737" Offset="0"/><GradientStop Color="#F0181818" Offset="0.48"/><GradientStop Color="#E2080808" Offset="1"/></LinearGradientBrush></Border.Background><Border.BorderBrush><LinearGradientBrush StartPoint="0,0" EndPoint="0.8,1"><GradientStop Color="#BEFFFFFF" Offset="0"/><GradientStop Color="#2DFFFFFF" Offset="0.55"/><GradientStop Color="#60FFFFFF" Offset="1"/></LinearGradientBrush></Border.BorderBrush>
  <StackPanel>
   <Grid x:Name="Bar" Height="35">
    <Grid.ColumnDefinitions><ColumnDefinition Width="31"/><ColumnDefinition Width="84"/><ColumnDefinition Width="*"/><ColumnDefinition Width="35"/><ColumnDefinition Width="35"/><ColumnDefinition Width="35"/><ColumnDefinition Width="35"/><ColumnDefinition Width="30"/><ColumnDefinition Width="24"/></Grid.ColumnDefinitions>
    <Border x:Name="Brand" Width="27" Height="27" Background="#4DFFFFFF" CornerRadius="13" ToolTip="Leo" HorizontalAlignment="Left"><TextBlock Text="L" FontWeight="Bold" FontSize="16" VerticalAlignment="Center" HorizontalAlignment="Center" Foreground="White"/></Border>
    <TextBlock x:Name="ModeBadge" Grid.Column="1" Text="Gemini" FontSize="11" Foreground="#DADADA" VerticalAlignment="Center" HorizontalAlignment="Center" ToolTip="Current mode; change in Settings"/>
    <TextBox x:Name="Command" Grid.Column="2" Margin="3,1" Height="32" FontSize="13" ToolTip="Type a command and press Enter" AutomationProperties.Name="Command"/>
    <Button x:Name="Mic" Grid.Column="3" Content="&#xE720;" FontFamily="Segoe MDL2 Assets" FontSize="14" ToolTip="Speak a command"/>
    <Button x:Name="Run" Grid.Column="4" Content="&#xE768;" FontFamily="Segoe MDL2 Assets" Background="#65FFFFFF" ToolTip="Run (Enter)"/>
    <Button x:Name="Pause" Grid.Column="5" Content="&#xE769;" FontFamily="Segoe MDL2 Assets" IsEnabled="False" ToolTip="Pause / Resume"/>
    <Button x:Name="Stop" Grid.Column="6" Content="&#xE71A;" FontFamily="Segoe MDL2 Assets" IsEnabled="False" ToolTip="Stop"/>
    <Button x:Name="Expand" Grid.Column="7" Content="&#xE713;" FontFamily="Segoe MDL2 Assets" FontSize="13" ToolTip="Open settings and results"/>
    <Button x:Name="Close" Grid.Column="8" Content="&#xE711;" FontFamily="Segoe MDL2 Assets" FontSize="12" ToolTip="Close Leo"/>
   </Grid>
   <ScrollViewer x:Name="Details" Visibility="Collapsed" Margin="4,10,4,2" MaxHeight="580" VerticalScrollBarVisibility="Auto" HorizontalScrollBarVisibility="Disabled"><StackPanel>
    <TextBlock Text="Leo settings and results" Foreground="White" FontSize="18" FontWeight="SemiBold" Margin="0,0,0,8"/><TextBlock Text="Mode" FontSize="11"/><ComboBox x:Name="Mode" Height="30" SelectedIndex="1" Margin="0,2,0,8"><ComboBoxItem Content="Ollama" Tag="ollama"/><ComboBoxItem Content="Gemini" Tag="gemini"/><ComboBoxItem Content="Local" Tag="desktop"/></ComboBox>
    <Grid><Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions><TextBlock x:Name="Status" FontSize="12" Text="Ready" VerticalAlignment="Center"/><ComboBox x:Name="Browser" Grid.Column="1" Width="105" Height="26" SelectedIndex="0" ToolTip="Browser"><ComboBoxItem Content="Chrome" Tag="chrome"/><ComboBoxItem Content="Edge" Tag="edge"/></ComboBox></Grid>
    <StackPanel x:Name="OllamaSettings" Margin="0,5"><TextBlock Text="Local model" FontSize="11"/><ComboBox x:Name="Models" Height="27" IsEditable="False"/></StackPanel>
    <StackPanel x:Name="GeminiSettings" Visibility="Collapsed" Margin="0,5"><TextBlock Text="Free Gemini API (billing must be disabled)" FontSize="11"/><Grid><Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions><PasswordBox x:Name="ApiKey" Height="29" Margin="0,4,6,4"/><Button x:Name="Connect" Grid.Column="1" Content="Connect"/></Grid><Button x:Name="GetKey" Content="Get free API key" HorizontalAlignment="Left"/><CheckBox x:Name="FreeTier" Content="My API project is free-tier; billing is disabled"/><CheckBox x:Name="Consent" Content="Allow redacted public context to Gemini for this mission"/></StackPanel>
    <StackPanel x:Name="LocalSettings" Visibility="Collapsed" Margin="0,5"><TextBlock Text="Authorized folder for file tasks" FontSize="11"/><TextBox x:Name="Folder" Height="30"/><CheckBox x:Name="WriteApproval" Content="Allow creating a new text note (no overwrite)"/></StackPanel>
    <TextBlock Text="Voice engine" FontSize="11" Margin="0,5,0,2"/><ComboBox x:Name="VoiceEngine" Height="28" SelectedIndex="0"><ComboBoxItem Content="Moonshine offline (English)" Tag="moonshine"/><ComboBoxItem Content="Windows offline" Tag="windows"/><ComboBoxItem Content="Whisper cloud (Groq free tier)" Tag="whisper"/></ComboBox><StackPanel x:Name="WhisperSettings" Visibility="Collapsed"><TextBlock Text="Your own Groq API key (free plan only)" FontSize="11"/><Grid><Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions><PasswordBox x:Name="WhisperKey" Height="29" Margin="0,4,6,4"/><Button x:Name="WhisperConnect" Grid.Column="1" Content="Connect"/></Grid><Button x:Name="WhisperGetKey" Content="Get free Groq key" HorizontalAlignment="Left"/><CheckBox x:Name="WhisperFree" Content="My Groq organization is on the free plan"/><CheckBox x:Name="WhisperConsent" Content="Send my 8-second mic recording to Groq when I click Mic"/><TextBlock Text="Audio is sent only on Mic click, then the local temporary recording is deleted." TextWrapping="Wrap" FontSize="10"/></StackPanel><TextBlock Text="Voice backup: focus the command and press Win+H to use Windows voice typing (Windows may use online speech)." FontSize="10" TextWrapping="Wrap" Opacity=".7"/><CheckBox x:Name="WindowControl" Content="AI control of one selected desktop window (approve every action)"/><TextBox x:Name="TargetWindow" Height="28" ToolTip="Exact visible window title (use List windows first)"/><CheckBox x:Name="WindowConsent" Content="Allow redacted selected-window control labels to Gemini"/><StackPanel x:Name="ApprovalPanel" Visibility="Collapsed" Margin="0,6"><TextBlock x:Name="ApprovalText" TextWrapping="Wrap" Foreground="White"/><StackPanel Orientation="Horizontal" Margin="0,4"><Button x:Name="Approve" Content="Approve action"/><Button x:Name="Deny" Content="Skip"/></StackPanel></StackPanel><TextBlock x:Name="Message" Foreground="#FFFFFF" TextWrapping="Wrap" FontSize="12" MaxHeight="58" Margin="0,4"/>
    <TextBlock Text="Activity" FontSize="11" Opacity=".65" Margin="0,5,0,2"/>
    <TextBox x:Name="Events" Height="95" TextWrapping="Wrap" FontSize="11" IsReadOnly="True" VerticalScrollBarVisibility="Auto"/>
    <TextBlock Text="Result" FontSize="11" Opacity=".65" Margin="0,6,0,2"/>
    <TextBox x:Name="Output" Height="125" TextWrapping="Wrap" IsReadOnly="True" VerticalScrollBarVisibility="Auto" AcceptsReturn="True"/>
   </StackPanel></ScrollViewer>
  </StackPanel>
 </Border>
</Window>
'@
$reader=[Xml.XmlNodeReader]::new([xml]$xaml)
$window=[Windows.Markup.XamlReader]::Load($reader)
foreach($name in @('Bar','Brand','ModeBadge','Mode','Command','Mic','Run','Pause','Stop','Expand','Close','Details','Status','Browser','OllamaSettings','Models','GeminiSettings','ApiKey','Connect','GetKey','FreeTier','Consent','LocalSettings','Folder','WriteApproval','Message','Events','Output','WindowControl','TargetWindow','WindowConsent','ApprovalPanel','ApprovalText','Approve','Deny','VoiceEngine','WhisperSettings','WhisperKey','WhisperConnect','WhisperGetKey','WhisperFree','WhisperConsent')){Set-Variable -Scope Script -Name $name -Value $window.FindName($name)}
$script:window=$window
$parent=$Details.Parent;[void]$parent.Children.Remove($Details);$Details.Visibility='Visible';$Details.Margin=[Windows.Thickness]::new(16)
$script:settingsWindow=[Windows.Window]::new();$script:settingsWindow.Title='Leo Settings and Results';$script:settingsWindow.Width=560;$script:settingsWindow.SizeToContent='Height';$script:settingsWindow.Background=[Windows.Media.BrushConverter]::new().ConvertFromString('#191919');$script:settingsWindow.Foreground=[Windows.Media.Brushes]::White;$script:settingsWindow.Resources=$window.Resources;$script:settingsWindow.Content=$Details;$script:settingsWindow.WindowStartupLocation='CenterScreen';$script:settingsWindow.ShowInTaskbar=$true;$script:settingsWindow.Topmost=$false;$script:settingsWindow.Add_Closing({param($sender,$e)if(!$script:closing){$e.Cancel=$true;$script:settingsWindow.Hide();$script:isExpanded=$false}})
function Get-Mode { [string]$script:Mode.SelectedItem.Tag }
function Expand-Island($show){$script:isExpanded=[bool]$show;if($show){if(!$script:settingsWindow.IsVisible){$script:settingsWindow.Show()};[void]$script:settingsWindow.Activate()}else{$script:settingsWindow.Hide()}}
function Set-Message([string]$text){$script:Message.Text=$text;$script:Brand.ToolTip=if($text){$text}else{'Leo'};if($text){$script:ModeBadge.Text='Review'}}
function Queue-Job([string]$name,[string]$path,$body=$null){
 if($script:jobs.ContainsKey($name)){return}
 if($null -eq $body){$task=$script:client.GetAsync('api/'+$path)}else{$json=ConvertTo-Json -InputObject $body -Depth 6 -Compress;$content=[System.Net.Http.StringContent]::new($json,[Text.Encoding]::UTF8,'application/json');$task=$script:client.PostAsync('api/'+$path,$content)}
 $script:jobs[$name]=$task
}
function Set-ModePanels {
 $mode=Get-Mode
 $script:ModeBadge.Text=[string]$script:Mode.SelectedItem.Content
 $script:OllamaSettings.Visibility=if($mode -eq 'ollama'){'Visible'}else{'Collapsed'}
 $script:GeminiSettings.Visibility=if($mode -eq 'gemini'){'Visible'}else{'Collapsed'}
 $script:LocalSettings.Visibility=if($mode -eq 'desktop'){'Visible'}else{'Collapsed'}
 $script:Browser.IsEnabled=($mode -ne 'desktop')
 
}
function Apply-State($s){
 if($s.geminiConfigured -and !$script:boot.geminiConfigured){$script:boot.geminiConfigured=$true;$script:Mode.SelectedIndex=1;Set-ModePanels}
 $script:state=[string]$s.status
 $names=@{idle='Ready';running='Working';paused='Paused';stopping='Stopping';complete='Done';error='Needs attention';partial='Partial result';stopped='Stopped';awaiting_approval='Review action'}
 $script:Status.Text=$names[$script:state]
 $busy=$script:state -in @('running','paused','stopping','awaiting_approval')
 if($busy){$last=@($s.events)|Select-Object -Last 1;$script:ModeBadge.Text=if($script:state -eq 'paused'){'Paused'}elseif($script:state -eq 'awaiting_approval'){'Review'}elseif($last.type -eq 'drawing'){'Drawing'}elseif($last.type -eq 'thinking'){'Planning'}elseif($script:state -eq 'stopping'){'Stopping'}else{'Working'};if($last.text){$script:ModeBadge.ToolTip=[string]$last.text}}
 $script:Run.IsEnabled=(!$busy -and !$script:listening)
 $script:Mic.IsEnabled=(!$busy -and !$script:listening)
 $script:Pause.IsEnabled=($script:state -in @('running','paused') -and $s.provider -ne 'desktop')
 $script:Pause.Content=if($script:state -eq 'paused'){[char]0xE768}else{[char]0xE769}
 $script:Pause.ToolTip=if($script:state -eq 'paused'){'Resume'}else{'Pause'}
 $script:Stop.IsEnabled=($busy -or $script:listening -or $script:state -ne 'idle')
 $script:Brand.Background=if($script:state -eq 'running'){[Windows.Media.BrushConverter]::new().ConvertFromString('#70FFFFFF')}elseif($script:state -eq 'paused'){[Windows.Media.BrushConverter]::new().ConvertFromString('#AAAAAA')}else{[Windows.Media.BrushConverter]::new().ConvertFromString('#4DFFFFFF')}
 if($s.approval){$script:ApprovalPanel.Visibility='Visible';$script:ApprovalText.Text=('Allow '+$s.approval.action+' on '+$s.approval.name+' in '+$s.approval.title+$(if($s.approval.value){' with text: '+$s.approval.value}));if($script:approvalId -ne $s.approval.id){$script:approvalId=$s.approval.id;Expand-Island $true}}else{$script:ApprovalPanel.Visibility='Collapsed';$script:approvalId=''}
 $eventText=(@($s.events)|ForEach-Object{"$($_.type): $($_.text)"}) -join [Environment]::NewLine
 if($script:Events.Text -ne $eventText){$script:Events.Text=$eventText;$script:Events.ScrollToEnd()}
 if([string]$s.result -ne $script:lastOutput){$script:lastOutput=[string]$s.result;$script:Output.Text=$script:lastOutput;if($script:lastOutput){$script:Brand.ToolTip=$script:lastOutput.Substring(0,[Math]::Min(200,$script:lastOutput.Length));$script:ModeBadge.Text=if($script:state -in @('error','partial')){'Review'}else{'Done'};if($script:showResultOnChange -and ($script:state -in @('error','partial') -or $script:lastOutput -notmatch '^Opened ')){Expand-Island $true};$script:showResultOnChange=$false}}
}
function Auto-Desktop {
 if($script:Command.Text -match '^(list|show)\s+(files|folder contents)\b|^find files\b|^read file\b|^create note\b'){$script:Mode.SelectedIndex=2}elseif((Get-Mode) -eq 'desktop'){$script:Mode.SelectedIndex=if($script:boot.geminiConfigured){1}else{0}}
}
function Run-Command {
 if($script:state -in @('running','paused','stopping','awaiting_approval') -or $script:jobs.ContainsKey('run')){return}
 if([string]::IsNullOrWhiteSpace($script:Command.Text)){Set-Message 'Type or speak a command.';return}
 if(!$script:WindowControl.IsChecked){Auto-Desktop};$mode=Get-Mode
 
 if(!$script:WindowControl.IsChecked -and $script:Command.Text -match '^(list|show)\s+(files|folder contents)\b|^find files\b|^read file\b|^create note\b' -and [string]::IsNullOrWhiteSpace($script:Folder.Text)){Set-Message 'Select an authorized folder for file tasks.';Expand-Island $true;return}
 $script:showResultOnChange=$true;$script:ModeBadge.Text='Working';$script:Message.Text='';$script:Run.IsEnabled=$false;$script:Stop.IsEnabled=$true
 Queue-Job 'run' 'run' @{task=$script:Command.Text;provider=$mode;model=[string]$script:Models.SelectedItem;browser=[string]$script:Browser.SelectedItem.Tag;cloudConsent=[bool]$script:Consent.IsChecked;folder=$script:Folder.Text;allowFileWrites=[bool]$script:WriteApproval.IsChecked;windowControl=[bool]$script:WindowControl.IsChecked;targetWindow=$script:TargetWindow.Text;windowConsent=[bool]$script:WindowConsent.IsChecked}
}
$Mode.Add_SelectionChanged({Set-ModePanels})
$Run.Add_Click({Run-Command})
$Command.Add_KeyDown({param($s,$e)if($e.Key -eq 'Return'){$e.Handled=$true;Run-Command}})
$Mic.Add_Click({$engine=[string]$script:VoiceEngine.SelectedItem.Tag;if($engine -eq 'whisper' -and (!$script:boot.whisperConfigured -or !$script:WhisperConsent.IsChecked)){Set-Message 'Connect Groq and approve the microphone transfer in Settings.';Expand-Island $true;return};$script:listening=$true;$script:Mic.Content=[char]0xE7C8;$script:Mic.IsEnabled=$false;$script:Stop.IsEnabled=$true;$script:ModeBadge.Text='Listening';$script:Command.ToolTip='Speak now';Queue-Job 'listen' 'listen' @{engine=$engine;consent=[bool]$script:WhisperConsent.IsChecked}})
$Pause.Add_Click({if($script:state -eq 'paused'){Queue-Job 'resume' 'resume' @{}}else{Queue-Job 'pause' 'pause' @{}}})
$Approve.Add_Click({if($script:approvalId){Queue-Job 'approve' 'approve' @{id=$script:approvalId;allow=$true}}})
$Deny.Add_Click({if($script:approvalId){Queue-Job 'deny' 'approve' @{id=$script:approvalId;allow=$false}}})
$Stop.Add_Click({Queue-Job 'stop' 'stop' @{}})
$Expand.Add_Click({Expand-Island (!$script:isExpanded)})
$GetKey.Add_Click({Start-Process 'https://aistudio.google.com/api-keys'})
$VoiceEngine.Add_SelectionChanged({$script:WhisperSettings.Visibility=if($script:VoiceEngine.SelectedItem.Tag -eq 'whisper'){'Visible'}else{'Collapsed'}})
$WhisperGetKey.Add_Click({Start-Process 'https://console.groq.com/keys'})
$WhisperConnect.Add_Click({if(!$script:WhisperFree.IsChecked){Set-Message 'Confirm your Groq organization is on the free plan.';return};Queue-Job 'configure-whisper' 'configure-whisper' @{key=$script:WhisperKey.Password;freeTier=$true};$script:WhisperKey.Clear()})
$Connect.Add_Click({if(!$script:FreeTier.IsChecked){Set-Message 'Confirm billing is disabled first.';return};Queue-Job 'configure' 'configure-gemini' @{key=$script:ApiKey.Password;freeTier=$true};$script:ApiKey.Clear()})
$Close.Add_Click({if($script:state -in @('running','paused','stopping','awaiting_approval') -or $script:listening){Queue-Job 'stop' 'stop' @{};Set-Message 'Stopping. Close again when done.'}else{$script:closing=$true;$script:settingsWindow.Close();$script:window.Close()}})
$window.Add_PreviewKeyDown({param($s,$e)if($e.Key -eq 'Escape'){if($script:state -in @('running','paused','stopping','awaiting_approval') -or $script:listening){Queue-Job 'stop' 'stop' @{};$e.Handled=$true}else{Expand-Island $false}}})
$Brand.Add_MouseLeftButtonDown({try{$script:window.DragMove()}catch{}})
$script:timer=[Windows.Threading.DispatcherTimer]::new()
$timer.Interval=[TimeSpan]::FromMilliseconds(450)
$timer.Add_Tick({
 foreach($name in @($script:jobs.Keys)){
  $task=$script:jobs[$name];if(!$task.IsCompleted){continue}
  $script:jobs.Remove($name)
  try{
   $response=$task.GetAwaiter().GetResult();$raw=$response.Content.ReadAsStringAsync().GetAwaiter().GetResult();$data=$raw|ConvertFrom-Json
   if(!$response.IsSuccessStatusCode){throw [string]$data.error}
   switch($name){
    'state' {Apply-State $data}
    'models' {$script:Models.Items.Clear();foreach($m in $data.models){[void]$script:Models.Items.Add([string]$m.name)};if($script:Models.Items.Count -eq 0){[void]$script:Models.Items.Add([string]$script:boot.model)};$script:Models.SelectedIndex=0}
    'listen' {$script:listening=$false;$script:Mic.Content=[char]0xE720;$script:Command.Text=[string]$data.text;Auto-Desktop;[void]$script:Command.Focus();if($data.grammar -eq 'Moonshine offline' -and $data.text -match '^(open|launch|search|list|show)\s' -and $data.text -notmatch '(?i)delete|remove|send|submit|buy|pay|install|close|credential|password|reset'){Run-Command}elseif($data.grammar -in @('Cloud Whisper','Moonshine offline')){$script:ModeBadge.Text='Review';$script:Command.ToolTip='Review transcript and press Enter to run.';$script:Message.Text='Speech captured. Review and press Enter.'}elseif([double]$data.confidence -lt 0.50){Set-Message ('Low confidence. Review: '+[string]$data.text)}elseif($data.grammar -eq 'Leo commands' -and $data.text -match '^(open|list)\s'){Run-Command}else{$script:ModeBadge.Text='Review';$script:Message.Text='Heard your command. Press Enter or Run to execute.'}}
    'configure' {$script:boot.geminiConfigured=$true;Set-Message 'Gemini key connected in memory.'}
    'configure-whisper' {$script:boot.whisperConfigured=$true;Set-Message 'Whisper key connected in memory. Approve audio sharing then click Mic.'}
   }
   $response.Dispose()
  }catch{if($name -eq 'listen'){$script:listening=$false;$script:Mic.Content=[char]0xE720};Set-Message ($_.Exception.Message -replace '(?:AIza|AQ\.|gsk_)[A-Za-z0-9_-]+','[REDACTED]')}
 }
 Queue-Job 'state' 'state'
})
$area=[Windows.SystemParameters]::WorkArea
$window.Left=$area.Left+($area.Width-$window.Width)/2
$window.Top=$area.Top+12;$Details.MaxHeight=[Math]::Max(220,[Math]::Min(580,$area.Height-100))
$window.Add_Closed({$script:closing=$true;try{$script:settingsWindow.Close()}catch{};$script:timer.Stop();$script:client.Dispose()})
$Mode.SelectedIndex=if($boot.geminiConfigured){1}else{0};if($boot.whisperConfigured){$VoiceEngine.SelectedIndex=2}elseif($boot.moonshineReady){$VoiceEngine.SelectedIndex=0}else{$VoiceEngine.SelectedIndex=1};Set-ModePanels
Queue-Job 'models' 'models';Queue-Job 'state' 'state'
if($SmokeTest){$window.Show();$window.UpdateLayout();$collapsed=$window.ActualHeight;Expand-Island $true;$script:settingsWindow.UpdateLayout();$window.UpdateLayout();$after=$window.ActualHeight;Write-Output ('Island visible='+$window.IsVisible+'; top='+$window.Top+'; width='+$window.ActualWidth+'; fixedHeight='+$collapsed+'; afterSettingsOpen='+$after+'; separateSettings='+$script:settingsWindow.IsVisible);$script:closing=$true;$script:settingsWindow.Close();$window.Close();if($after -ne $collapsed){exit 1};exit 0}
$timer.Start()
[void]$window.ShowDialog()

