param([switch]$SmokeTest)
$ErrorActionPreference='Stop'
Add-Type -AssemblyName PresentationFramework,PresentationCore,WindowsBase,System.Net.Http
$base='http://127.0.0.1:4781'
$script:client=[System.Net.Http.HttpClient]::new()
$script:client.BaseAddress=[Uri]($base+'/')
$script:client.Timeout=[TimeSpan]::FromSeconds(25)
$script:client.DefaultRequestHeaders.Add('Origin',$base)
$script:boot=$script:client.GetStringAsync('api/bootstrap').GetAwaiter().GetResult()|ConvertFrom-Json
$script:client.DefaultRequestHeaders.Add('x-leo-token',[string]$script:boot.token)
$script:jobs=@{};$script:state='idle';$script:showResultOnChange=$false;$script:listening=$false;$script:isExpanded=$false;$script:lastOutput=''
$xaml=@'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml" Title="Leo Island" Width="620" SizeToContent="Height" ResizeMode="NoResize" WindowStyle="None" AllowsTransparency="True" Background="Transparent" Topmost="True" ShowInTaskbar="True" WindowStartupLocation="Manual" FontFamily="Segoe UI">
 <Window.Resources>
  <Style TargetType="Button"><Setter Property="Foreground" Value="#E8F2ED"/><Setter Property="Background" Value="#263731"/><Setter Property="BorderThickness" Value="0"/><Setter Property="Padding" Value="6,2"/><Setter Property="Height" Value="31"/><Setter Property="Margin" Value="2,0"/><Setter Property="Cursor" Value="Hand"/><Setter Property="Template"><Setter.Value><ControlTemplate TargetType="Button"><Border x:Name="B" Background="{TemplateBinding Background}" CornerRadius="9" Padding="{TemplateBinding Padding}"><ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/></Border><ControlTemplate.Triggers><Trigger Property="IsMouseOver" Value="True"><Setter TargetName="B" Property="Background" Value="#375548"/></Trigger><Trigger Property="IsEnabled" Value="False"><Setter TargetName="B" Property="Opacity" Value="0.38"/></Trigger></ControlTemplate.Triggers></ControlTemplate></Setter.Value></Setter></Style>
  <Style TargetType="TextBox"><Setter Property="Background" Value="#18251F"/><Setter Property="Foreground" Value="#F3F7F4"/><Setter Property="BorderBrush" Value="#3B5549"/><Setter Property="Padding" Value="6"/><Setter Property="VerticalContentAlignment" Value="Center"/><Setter Property="CaretBrush" Value="White"/></Style>
  <Style TargetType="TextBlock"><Setter Property="Foreground" Value="#D7E2DB"/></Style>
  <Style TargetType="CheckBox"><Setter Property="Foreground" Value="#D7E2DB"/><Setter Property="Margin" Value="0,5"/></Style>
 </Window.Resources>
 <Border Background="#14231D" BorderBrush="#4E6C60" BorderThickness="1" CornerRadius="23" Padding="10,8">
  <StackPanel>
   <Grid x:Name="Bar" Height="35">
    <Grid.ColumnDefinitions><ColumnDefinition Width="31"/><ColumnDefinition Width="84"/><ColumnDefinition Width="*"/><ColumnDefinition Width="35"/><ColumnDefinition Width="35"/><ColumnDefinition Width="35"/><ColumnDefinition Width="35"/><ColumnDefinition Width="30"/><ColumnDefinition Width="24"/></Grid.ColumnDefinitions>
    <Border x:Name="Brand" Width="27" Height="27" Background="#3E6A56" CornerRadius="13" ToolTip="Leo" HorizontalAlignment="Left"><TextBlock Text="L" FontWeight="Bold" FontSize="16" VerticalAlignment="Center" HorizontalAlignment="Center" Foreground="White"/></Border>
    <ComboBox x:Name="Mode" Grid.Column="1" Width="80" Height="30" SelectedIndex="1" VerticalAlignment="Center" ToolTip="Choose mode"><ComboBoxItem Content="Ollama" Tag="ollama"/><ComboBoxItem Content="Gemini" Tag="gemini"/><ComboBoxItem Content="Local" Tag="desktop"/></ComboBox>
    <TextBox x:Name="Command" Grid.Column="2" Margin="3,1" Height="32" FontSize="13" ToolTip="Type a command and press Enter" AutomationProperties.Name="Command"/>
    <Button x:Name="Mic" Grid.Column="3" Content="Mic" FontSize="11" ToolTip="Speak a command"/>
    <Button x:Name="Run" Grid.Column="4" Content="&#9654;" Background="#376B52" ToolTip="Run (Enter)"/>
    <Button x:Name="Pause" Grid.Column="5" Content="&#8545;" IsEnabled="False" ToolTip="Pause / Resume"/>
    <Button x:Name="Stop" Grid.Column="6" Content="&#9632;" IsEnabled="False" ToolTip="Stop"/>
    <Button x:Name="Expand" Grid.Column="7" Content="&#8964;" FontSize="16" ToolTip="Show details"/>
    <Button x:Name="Close" Grid.Column="8" Content="&#215;" FontSize="16" ToolTip="Close Leo"/>
   </Grid>
   <StackPanel x:Name="Details" Visibility="Collapsed" Margin="4,10,4,2">
    <Grid><Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions><TextBlock x:Name="Status" FontSize="12" Text="Ready" VerticalAlignment="Center"/><ComboBox x:Name="Browser" Grid.Column="1" Width="105" Height="26" SelectedIndex="0" ToolTip="Browser"><ComboBoxItem Content="Chrome" Tag="chrome"/><ComboBoxItem Content="Edge" Tag="edge"/></ComboBox></Grid>
    <StackPanel x:Name="OllamaSettings" Margin="0,5"><TextBlock Text="Local model" FontSize="11"/><ComboBox x:Name="Models" Height="27" IsEditable="False"/></StackPanel>
    <StackPanel x:Name="GeminiSettings" Visibility="Collapsed" Margin="0,5"><TextBlock Text="Free Gemini API (billing must be disabled)" FontSize="11"/><Grid><Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions><PasswordBox x:Name="ApiKey" Height="29" Margin="0,4,6,4"/><Button x:Name="Connect" Grid.Column="1" Content="Connect"/></Grid><Button x:Name="GetKey" Content="Get free API key" HorizontalAlignment="Left"/><CheckBox x:Name="FreeTier" Content="My API project is free-tier; billing is disabled"/><CheckBox x:Name="Consent" Content="Allow redacted public context to Gemini for this mission"/></StackPanel>
    <StackPanel x:Name="LocalSettings" Visibility="Collapsed" Margin="0,5"><TextBlock Text="Authorized folder for file tasks" FontSize="11"/><TextBox x:Name="Folder" Height="30"/><CheckBox x:Name="WriteApproval" Content="Allow creating a new text note (no overwrite)"/></StackPanel>
    <TextBlock x:Name="Message" Foreground="#F3CA91" TextWrapping="Wrap" FontSize="12" MaxHeight="58" Margin="0,4"/>
    <TextBlock Text="Activity" FontSize="11" Opacity=".65" Margin="0,5,0,2"/>
    <TextBox x:Name="Events" Height="95" TextWrapping="Wrap" FontSize="11" IsReadOnly="True" VerticalScrollBarVisibility="Auto"/>
    <TextBlock Text="Result" FontSize="11" Opacity=".65" Margin="0,6,0,2"/>
    <TextBox x:Name="Output" Height="125" TextWrapping="Wrap" IsReadOnly="True" VerticalScrollBarVisibility="Auto" AcceptsReturn="True"/>
   </StackPanel>
  </StackPanel>
 </Border>
</Window>
'@
$reader=[Xml.XmlNodeReader]::new([xml]$xaml)
$window=[Windows.Markup.XamlReader]::Load($reader)
foreach($name in @('Bar','Brand','Mode','Command','Mic','Run','Pause','Stop','Expand','Close','Details','Status','Browser','OllamaSettings','Models','GeminiSettings','ApiKey','Connect','GetKey','FreeTier','Consent','LocalSettings','Folder','WriteApproval','Message','Events','Output')){Set-Variable -Scope Script -Name $name -Value $window.FindName($name)}
$script:window=$window
function Get-Mode { [string]$script:Mode.SelectedItem.Tag }
function Expand-Island($show){$script:isExpanded=[bool]$show;$script:Details.Visibility=if($show){'Visible'}else{'Collapsed'};$script:Expand.Content=if($show){[char]8963}else{[char]8964}}
function Set-Message([string]$text){$script:Message.Text=$text;if($text){Expand-Island $true}}
function Queue-Job([string]$name,[string]$path,$body=$null){
 if($script:jobs.ContainsKey($name)){return}
 if($null -eq $body){$task=$script:client.GetAsync('api/'+$path)}else{$json=ConvertTo-Json -InputObject $body -Depth 6 -Compress;$content=[System.Net.Http.StringContent]::new($json,[Text.Encoding]::UTF8,'application/json');$task=$script:client.PostAsync('api/'+$path,$content)}
 $script:jobs[$name]=$task
}
function Set-ModePanels {
 $mode=Get-Mode
 $script:OllamaSettings.Visibility=if($mode -eq 'ollama'){'Visible'}else{'Collapsed'}
 $script:GeminiSettings.Visibility=if($mode -eq 'gemini'){'Visible'}else{'Collapsed'}
 $script:LocalSettings.Visibility=if($mode -eq 'desktop'){'Visible'}else{'Collapsed'}
 $script:Browser.IsEnabled=($mode -ne 'desktop')
 
}
function Apply-State($s){
 $script:state=[string]$s.status
 $names=@{idle='Ready';running='Working';paused='Paused';stopping='Stopping';complete='Done';error='Needs attention';partial='Partial result';stopped='Stopped'}
 $script:Status.Text=$names[$script:state]
 $busy=$script:state -in @('running','paused','stopping')
 $script:Run.IsEnabled=(!$busy -and !$script:listening)
 $script:Mic.IsEnabled=(!$busy -and !$script:listening)
 $script:Pause.IsEnabled=($script:state -in @('running','paused') -and $s.provider -ne 'desktop')
 $script:Pause.Content=if($script:state -eq 'paused'){[char]9654}else{[char]8545}
 $script:Pause.ToolTip=if($script:state -eq 'paused'){'Resume'}else{'Pause'}
 $script:Stop.IsEnabled=($busy -or $script:listening -or $script:state -ne 'idle')
 $script:Brand.Background=if($script:state -eq 'running'){[Windows.Media.BrushConverter]::new().ConvertFromString('#4EA477')}elseif($script:state -eq 'paused'){[Windows.Media.BrushConverter]::new().ConvertFromString('#A17941')}else{[Windows.Media.BrushConverter]::new().ConvertFromString('#3E6A56')}
 $eventText=(@($s.events)|ForEach-Object{"$($_.type): $($_.text)"}) -join [Environment]::NewLine
 if($script:Events.Text -ne $eventText){$script:Events.Text=$eventText;$script:Events.ScrollToEnd()}
 if([string]$s.result -ne $script:lastOutput){$script:lastOutput=[string]$s.result;$script:Output.Text=$script:lastOutput;if($script:lastOutput -and $script:showResultOnChange){Expand-Island $true}}
}
function Auto-Desktop {
 if($script:Command.Text -match '^(open|launch|start)\s+(notepad|calculator|file explorer|explorer)\b|^(list|show)\s+(files|folder contents)\b|^find files\b|^read file\b|^create note\b'){$script:Mode.SelectedIndex=2}
}
function Run-Command {
 if([string]::IsNullOrWhiteSpace($script:Command.Text)){Set-Message 'Type or speak a command.';return}
 Auto-Desktop;$mode=Get-Mode
 
 if($mode -eq 'desktop' -and $script:Command.Text -notmatch '^(open|launch|start)\b' -and [string]::IsNullOrWhiteSpace($script:Folder.Text)){Set-Message 'Select an authorized folder for file tasks.';return}
 $script:showResultOnChange=$true;$script:Message.Text='';$script:Run.IsEnabled=$false;$script:Stop.IsEnabled=$true
 Queue-Job 'run' 'run' @{task=$script:Command.Text;provider=$mode;model=[string]$script:Models.SelectedItem;browser=[string]$script:Browser.SelectedItem.Tag;cloudConsent=[bool]$script:Consent.IsChecked;folder=$script:Folder.Text;allowFileWrites=[bool]$script:WriteApproval.IsChecked}
}
$Mode.Add_SelectionChanged({Set-ModePanels})
$Run.Add_Click({Run-Command})
$Command.Add_KeyDown({param($s,$e)if($e.Key -eq 'Return'){$e.Handled=$true;Run-Command}})
$Mic.Add_Click({$script:listening=$true;$script:Mic.Content=[char]9679;$script:Mic.IsEnabled=$false;$script:Stop.IsEnabled=$true;$script:Command.ToolTip='Listening for up to 12 seconds';Queue-Job 'listen' 'listen' @{}})
$Pause.Add_Click({if($script:state -eq 'paused'){Queue-Job 'resume' 'resume' @{}}else{Queue-Job 'pause' 'pause' @{}}})
$Stop.Add_Click({Queue-Job 'stop' 'stop' @{}})
$Expand.Add_Click({Expand-Island (!$script:isExpanded)})
$GetKey.Add_Click({Start-Process 'https://aistudio.google.com/api-keys'})
$Connect.Add_Click({if(!$script:FreeTier.IsChecked){Set-Message 'Confirm billing is disabled first.';return};Queue-Job 'configure' 'configure-gemini' @{key=$script:ApiKey.Password;freeTier=$true};$script:ApiKey.Clear()})
$Close.Add_Click({if($script:state -in @('running','paused','stopping') -or $script:listening){Queue-Job 'stop' 'stop' @{};Set-Message 'Stopping. Close again when done.'}else{$script:window.Close()}})
$window.Add_PreviewKeyDown({param($s,$e)if($e.Key -eq 'Escape'){if($script:state -in @('running','paused','stopping') -or $script:listening){Queue-Job 'stop' 'stop' @{};$e.Handled=$true}else{Expand-Island $false}}})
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
    'listen' {$script:listening=$false;$script:Mic.Content='Mic';$script:Command.Text=[string]$data.text;Auto-Desktop;[void]$script:Command.Focus()}
    'configure' {$script:boot.geminiConfigured=$true;Set-Message 'Gemini key connected in memory.'}
   }
   $response.Dispose()
  }catch{if($name -eq 'listen'){$script:listening=$false;$script:Mic.Content='Mic'};Set-Message ($_.Exception.Message -replace 'AIza[A-Za-z0-9_-]+','[REDACTED]')}
 }
 Queue-Job 'state' 'state'
})
$area=[Windows.SystemParameters]::WorkArea
$window.Left=$area.Left+($area.Width-$window.Width)/2
$window.Top=$area.Top+12
$window.Add_Closed({$script:timer.Stop();$script:client.Dispose()})
if($boot.geminiConfigured){$Mode.SelectedIndex=1};Set-ModePanels
Queue-Job 'models' 'models';Queue-Job 'state' 'state'
if($SmokeTest){$window.Show();$window.UpdateLayout();$collapsed=$window.ActualHeight;Expand-Island $true;$window.UpdateLayout();$expanded=$window.ActualHeight;Write-Output ('Island visible='+$window.IsVisible+'; top='+$window.Top+'; width='+$window.ActualWidth+'; collapsed='+$collapsed+'; expanded='+$expanded);$window.Close();if($expanded -le $collapsed){exit 1};exit 0}
$timer.Start()
[void]$window.ShowDialog()
