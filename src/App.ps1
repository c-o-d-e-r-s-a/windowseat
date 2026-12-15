# The WindowSeat app (WPF): Wallpapers, Settings, Find more wallpapers, About, and a first-run welcome. Launched via
# conhost --headless (see Install.ps1's Set-WsShortcuts), so there is no console: errors show in the window or the log.
# It runs only while its window is open; the scheduled task does the rotating.

. "$PSScriptRoot\Common.ps1"
. "$PSScriptRoot\Schedule.ps1"   # Set-WindowseatSchedule
. "$PSScriptRoot\Rotate.ps1"     # Get-WallpaperFiles
. "$PSScriptRoot\Install.ps1"    # Set-WsShortcuts, Install-WsLively, Initialize-WsLively
# Dot-sourcing those rebinds their parameter names in this scope, so never use $Auto, $File, $Mode, $IntervalHours, $Silent or $StarterPack here.

$WsGithubPage = 'https://github.com/c-o-d-e-r-s-a/windowseat'
$WsLivelyPage = 'https://www.rocksdanister.com/lively/'
$WsRtlLocales = 'ar', 'he', 'fa', 'ur'
$WsVideoExtensions = '.mp4', '.webm', '.mkv', '.mov', '.avi', '.wmv'

# Bundled files sit next to the scripts once installed; in the repo they are at $RepoPath.
function Find-WsFile([string]$Name, [string]$RepoPath) {
    "$PSScriptRoot\$Name", "$PSScriptRoot\..\$RepoPath" | Where-Object { Test-Path -LiteralPath $_ -PathType Leaf } | Select-Object -First 1
}

# The cells of each Markdown table row in $Text, without the header and separator rows.
# ponytail: assumes one table per file and no "|" inside cells, which holds for docs/*.md.
function Get-WsMarkdownRows([string]$Text) {
    $Text -split "`r?`n" | Where-Object { $_ -match '^\|.*\|\s*$' } | Select-Object -Skip 2 |
        ForEach-Object { ,@($_.Trim().Trim('|').Split('|') | ForEach-Object { $_.Trim() }) }
}

# The "- " bullets under "## $Heading", without bold and code marks.
function Get-WsMarkdownBullets([string]$Text, [string]$Heading) {
    $inSection = $false
    foreach ($line in $Text -split "`r?`n") {
        if ($line -match '^##\s') { $inSection = $line -match "^##\s+$([regex]::Escape($Heading))\s*$"; continue }
        if ($inSection -and $line -match '^\s*-\s+(.+)$') { $Matches[1] -replace '\*\*|`', '' }
    }
}

# The first [text](http...) link in $Cell, or $null.
function Get-WsMarkdownLink([string]$Cell) {
    if ($Cell -match '\[([^\]]+)\]\((https?://[^)\s]+)\)') { [pscustomobject]@{ Text = $Matches[1]; Url = $Matches[2] } }
}

if ($MyInvocation.InvocationName -eq '.') { return }

# A second launch while the window is open does nothing.
$mutex = New-Object System.Threading.Mutex($false, 'Local\WindowseatApp')
try { $owned = $mutex.WaitOne(0) } catch [System.Threading.AbandonedMutexException] { $owned = $true }
if (-not $owned) { exit 0 }

Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase, System.Windows.Forms

$script:WsConfig = Get-Config
$script:WsBusy = $false
$script:WsRestart = $false
$lang = $script:WsConfig.language
if ($lang -eq 'auto') { $lang = (Get-UICulture).Name }
$release = Read-Json (Find-WsFile 'release.json' 'packs\starter\release.json')
$script:WsReleaseMb = if ($release -and $release.size_bytes -gt 0) { '{0:N0}' -f ($release.size_bytes / 1MB) }

# ---------- window ----------
# Text is filled in from locales/*.json: @@key@@ becomes Get-Text key. Pictures and video keep FlowDirection LeftToRight so RTL never mirrors them.
$xaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="@@appName@@" Width="1060" Height="720" MinWidth="780" MinHeight="560"
        WindowStartupLocation="CenterScreen" FontSize="14" Background="White" UseLayoutRounding="True">
  <Window.Resources>
    <SolidColorBrush x:Key="Muted" Color="#5F5F5F"/>
    <Style TargetType="Button">
      <Setter Property="Padding" Value="16,7"/>
      <Setter Property="Margin" Value="0,0,8,8"/>
      <Setter Property="Background" Value="#FBFBFB"/>
      <Setter Property="Foreground" Value="#1A1A1A"/>
      <Setter Property="BorderBrush" Value="#CFCFCF"/>
      <Setter Property="BorderThickness" Value="1"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Button">
            <Border x:Name="Bd" Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}"
                    BorderThickness="{TemplateBinding BorderThickness}" CornerRadius="4" Padding="{TemplateBinding Padding}">
              <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center" RecognizesAccessKey="False"/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="Bd" Property="Opacity" Value="0.85"/></Trigger>
              <Trigger Property="IsKeyboardFocused" Value="True"><Setter TargetName="Bd" Property="BorderBrush" Value="#1A1A1A"/></Trigger>
              <Trigger Property="IsEnabled" Value="False"><Setter TargetName="Bd" Property="Opacity" Value="0.45"/></Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
    <Style x:Key="Primary" TargetType="Button" BasedOn="{StaticResource {x:Type Button}}">
      <Setter Property="Background" Value="#0067C0"/>
      <Setter Property="Foreground" Value="White"/>
      <Setter Property="BorderBrush" Value="#0067C0"/>
    </Style>
    <Style x:Key="Heading" TargetType="TextBlock">
      <Setter Property="FontSize" Value="26"/>
      <Setter Property="FontWeight" Value="SemiBold"/>
      <Setter Property="TextWrapping" Value="Wrap"/>
      <Setter Property="Margin" Value="0,0,0,16"/>
    </Style>
    <Style x:Key="SubHeading" TargetType="TextBlock">
      <Setter Property="FontSize" Value="17"/>
      <Setter Property="FontWeight" Value="SemiBold"/>
      <Setter Property="TextWrapping" Value="Wrap"/>
      <Setter Property="Margin" Value="0,24,0,8"/>
    </Style>
    <Style x:Key="Note" TargetType="TextBlock">
      <Setter Property="Foreground" Value="{StaticResource Muted}"/>
      <Setter Property="TextWrapping" Value="Wrap"/>
    </Style>
    <Style TargetType="RadioButton">
      <Setter Property="Margin" Value="0,5"/>
      <Setter Property="VerticalContentAlignment" Value="Center"/>
    </Style>
    <Style TargetType="CheckBox">
      <Setter Property="VerticalContentAlignment" Value="Center"/>
    </Style>
    <Style x:Key="NavItem" TargetType="ListBoxItem">
      <Setter Property="Padding" Value="14,10"/>
      <Setter Property="Margin" Value="0,0,0,4"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="ListBoxItem">
            <Border x:Name="Bd" Background="Transparent" CornerRadius="4" Padding="{TemplateBinding Padding}">
              <ContentPresenter/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="Bd" Property="Background" Value="#E8E8E8"/></Trigger>
              <Trigger Property="IsSelected" Value="True">
                <Setter TargetName="Bd" Property="Background" Value="#DCE6F2"/>
                <Setter Property="FontWeight" Value="SemiBold"/>
              </Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
    <Style x:Key="Banner" TargetType="Border">
      <Setter Property="Background" Value="#FFF4CE"/>
      <Setter Property="BorderBrush" Value="#F0D58C"/>
      <Setter Property="BorderThickness" Value="1"/>
      <Setter Property="CornerRadius" Value="6"/>
      <Setter Property="Padding" Value="14"/>
    </Style>
  </Window.Resources>

  <Grid>
    <Grid x:Name="MainView" Visibility="Collapsed">
      <Grid.ColumnDefinitions>
        <ColumnDefinition Width="Auto" MinWidth="210"/>
        <ColumnDefinition Width="*"/>
      </Grid.ColumnDefinitions>

      <Border Background="#F3F3F3" BorderBrush="#E5E5E5" BorderThickness="0,0,1,0">
        <DockPanel Margin="12,20,12,16">
          <StackPanel DockPanel.Dock="Top" Orientation="Horizontal" Margin="8,0,8,24">
            <Image x:Name="NavLogo" Width="32" Height="32" FlowDirection="LeftToRight"/>
            <TextBlock Text="@@appName@@" FontSize="18" FontWeight="SemiBold" VerticalAlignment="Center" Margin="10,0,0,0"/>
          </StackPanel>
          <ListBox x:Name="Nav" Background="Transparent" BorderThickness="0" ItemContainerStyle="{StaticResource NavItem}"
                   ScrollViewer.HorizontalScrollBarVisibility="Disabled">
            <ListBoxItem Content="@@navWallpapers@@"/>
            <ListBoxItem Content="@@navSettings@@"/>
            <ListBoxItem Content="@@findMoreButton@@"/>
            <ListBoxItem Content="@@aboutLink@@"/>
          </ListBox>
        </DockPanel>
      </Border>

      <Grid Grid.Column="1" Margin="32,24,32,20">
        <Grid.RowDefinitions>
          <RowDefinition Height="Auto"/>
          <RowDefinition Height="*"/>
        </Grid.RowDefinitions>

        <Border x:Name="LivelyBanner" Style="{StaticResource Banner}" Visibility="Collapsed" Margin="0,0,0,16">
          <DockPanel>
            <Button x:Name="BannerGetLively" DockPanel.Dock="Right" Content="@@livelyMissingButton@@" Margin="12,0,0,0"/>
            <TextBlock Text="@@livelyMissingBanner@@" TextWrapping="Wrap" VerticalAlignment="Center"/>
          </DockPanel>
        </Border>

        <!-- Wallpapers -->
        <Grid x:Name="PageWallpapers" Grid.Row="1">
          <Grid.RowDefinitions>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="*"/>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="Auto"/>
          </Grid.RowDefinitions>
          <TextBlock Style="{StaticResource Heading}" Text="@@navWallpapers@@" Margin="0,0,0,4"/>
          <StackPanel Grid.Row="1" Margin="0,0,0,16">
            <TextBlock x:Name="FolderCount" Style="{StaticResource Note}"/>
            <TextBlock x:Name="FolderPath" Foreground="{StaticResource Muted}" FontSize="12" TextTrimming="CharacterEllipsis"/>
          </StackPanel>
          <Grid x:Name="ListArea" Grid.Row="2">
            <Grid.ColumnDefinitions>
              <ColumnDefinition Width="2*" MinWidth="200"/>
              <ColumnDefinition Width="20"/>
              <ColumnDefinition Width="3*"/>
            </Grid.ColumnDefinitions>
            <ListBox x:Name="WallList" BorderBrush="#E5E5E5" ScrollViewer.HorizontalScrollBarVisibility="Disabled"/>
            <Border x:Name="PreviewBox" Grid.Column="2" Background="#1F1F1F" CornerRadius="6" ClipToBounds="True">
              <Grid>
                <MediaElement x:Name="Player" LoadedBehavior="Manual" UnloadedBehavior="Close" IsMuted="True" Stretch="Uniform" FlowDirection="LeftToRight"/>
                <Image x:Name="Picture" Stretch="Uniform" FlowDirection="LeftToRight"/>
                <TextBlock x:Name="PreviewNote" Foreground="#E0E0E0" TextWrapping="Wrap" TextAlignment="Center" VerticalAlignment="Center" Margin="24"/>
              </Grid>
            </Border>
          </Grid>
          <Border x:Name="EmptyPanel" Grid.Row="2" Visibility="Collapsed" Background="#F7F7F7" CornerRadius="6" Padding="32">
            <StackPanel VerticalAlignment="Center" HorizontalAlignment="Center" MaxWidth="480">
              <TextBlock Text="@@wallpapersEmpty@@" TextWrapping="Wrap" TextAlignment="Center" Margin="0,0,0,16"/>
              <Button x:Name="EmptyFindMore" Content="@@findMoreButton@@" HorizontalAlignment="Center" Margin="0"/>
            </StackPanel>
          </Border>
          <WrapPanel Grid.Row="3" Margin="0,16,0,0">
            <Button x:Name="SetNow" Style="{StaticResource Primary}" Content="@@setNowButton@@"/>
            <Button x:Name="ChangeNow" Content="@@changeNowButton@@"/>
            <Button x:Name="OpenFolder" Content="@@openFolderButton@@"/>
            <Button x:Name="ChooseFolder" Content="@@chooseFolderButton@@"/>
            <Button x:Name="Starter" Visibility="Collapsed"/>
          </WrapPanel>
          <TextBlock x:Name="WallStatus" Grid.Row="4" Style="{StaticResource Note}"/>
        </Grid>

        <!-- Settings -->
        <ScrollViewer x:Name="PageSettings" Grid.Row="1" Visibility="Collapsed" VerticalScrollBarVisibility="Auto" HorizontalScrollBarVisibility="Disabled">
          <StackPanel MaxWidth="680" HorizontalAlignment="Left">
            <TextBlock Style="{StaticResource Heading}" Text="@@navSettings@@"/>
            <TextBlock Style="{StaticResource SubHeading}" Text="@@modeGroupTitle@@" Margin="0,0,0,8"/>
            <StackPanel x:Name="ModeList">
              <StackPanel x:Name="DailyTimeRow" Orientation="Horizontal" Margin="26,2,0,4">
                <TextBlock Text="@@modeDailyAt@@" VerticalAlignment="Center" Margin="0,0,8,0"/>
                <ComboBox x:Name="DailyHour" MinWidth="56"/>
                <TextBlock Text=":" VerticalAlignment="Center" Margin="4,0"/>
                <ComboBox x:Name="DailyMinute" MinWidth="56"/>
              </StackPanel>
              <StackPanel x:Name="HoursRow" Orientation="Horizontal" Margin="26,2,0,4">
                <ComboBox x:Name="Hours" MinWidth="70"/>
                <TextBlock Text="@@modeHoursUnit@@" VerticalAlignment="Center" Margin="8,0,0,0"/>
              </StackPanel>
            </StackPanel>
            <TextBlock Style="{StaticResource SubHeading}" Text="@@orderGroupTitle@@"/>
            <RadioButton x:Name="OrderShuffle"><TextBlock Text="@@orderShuffle@@" TextWrapping="Wrap"/></RadioButton>
            <RadioButton x:Name="OrderSequential"><TextBlock Text="@@orderSequential@@" TextWrapping="Wrap"/></RadioButton>
            <StackPanel x:Name="ScreensSection" Visibility="Collapsed">
              <TextBlock Style="{StaticResource SubHeading}" Text="@@screensGroupTitle@@"/>
              <RadioButton x:Name="ScreensSame"><TextBlock Text="@@screensSame@@" TextWrapping="Wrap"/></RadioButton>
              <RadioButton x:Name="ScreensDifferent"><TextBlock Text="@@screensDifferent@@" TextWrapping="Wrap"/></RadioButton>
            </StackPanel>
            <TextBlock Style="{StaticResource SubHeading}" Text="@@languageGroupTitle@@"/>
            <ComboBox x:Name="Language" MinWidth="280" HorizontalAlignment="Left"/>
            <DockPanel Margin="0,32,0,0">
              <Button x:Name="Save" Style="{StaticResource Primary}" Content="@@saveButton@@" Padding="28,7"/>
              <TextBlock x:Name="SavedText" Style="{StaticResource Note}" VerticalAlignment="Center" Margin="8,0,0,8"/>
            </DockPanel>
          </StackPanel>
        </ScrollViewer>

        <!-- Find more wallpapers -->
        <Grid x:Name="PageFindMore" Grid.Row="1" Visibility="Collapsed">
          <Grid.RowDefinitions>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="*"/>
          </Grid.RowDefinitions>
          <TextBlock Style="{StaticResource Heading}" Text="@@findMoreButton@@"/>
          <TabControl Grid.Row="1" BorderThickness="0,1,0,0" Padding="0,16,0,0" Background="White">
            <TabItem Header="@@findMoreSites@@" Padding="12,6">
              <ScrollViewer VerticalScrollBarVisibility="Auto" HorizontalScrollBarVisibility="Disabled">
                <StackPanel x:Name="SitesPanel" MaxWidth="760" HorizontalAlignment="Left" Margin="0,0,12,0"/>
              </ScrollViewer>
            </TabItem>
            <TabItem Header="@@findMoreRecs@@" Padding="12,6">
              <ScrollViewer VerticalScrollBarVisibility="Auto" HorizontalScrollBarVisibility="Disabled">
                <StackPanel x:Name="RecsPanel" MaxWidth="760" HorizontalAlignment="Left" Margin="0,0,12,0"/>
              </ScrollViewer>
            </TabItem>
          </TabControl>
        </Grid>

        <!-- About -->
        <ScrollViewer x:Name="PageAbout" Grid.Row="1" Visibility="Collapsed" VerticalScrollBarVisibility="Auto" HorizontalScrollBarVisibility="Disabled">
          <StackPanel MaxWidth="760" HorizontalAlignment="Left" Margin="0,0,12,0">
            <StackPanel Orientation="Horizontal" Margin="0,0,0,16">
              <Image x:Name="AboutLogo" Width="80" Height="80" FlowDirection="LeftToRight"/>
              <StackPanel VerticalAlignment="Center" Margin="18,0,0,0">
                <TextBlock Text="@@appName@@" FontSize="26" FontWeight="SemiBold"/>
                <TextBlock x:Name="AboutVersion" Style="{StaticResource Note}"/>
              </StackPanel>
            </StackPanel>
            <TextBlock x:Name="AboutMadeBy" TextWrapping="Wrap"/>
            <TextBlock Margin="0,4,0,0"><Hyperlink x:Name="GithubLink"/></TextBlock>
            <Button x:Name="OpenLog" Content="@@openLogLink@@" HorizontalAlignment="Left" Margin="0,16,0,4"/>
            <TextBlock x:Name="AboutStatus" Style="{StaticResource Note}"/>
            <TextBlock Style="{StaticResource SubHeading}" Text="@@aboutCredits@@"/>
            <TextBlock Text="@@aboutCreditLively@@" TextWrapping="Wrap"/>
            <TextBlock Margin="0,2,0,8"><Hyperlink x:Name="LivelyLink"/></TextBlock>
            <TextBlock x:Name="AboutCreditRecs" TextWrapping="Wrap"/>
            <StackPanel x:Name="StarterCredits" Visibility="Collapsed">
              <TextBlock Text="@@aboutCreditStarter@@" FontWeight="SemiBold" Margin="0,16,0,6"/>
              <TextBox x:Name="StarterCreditsBox" IsReadOnly="True" TextWrapping="Wrap" MaxHeight="180"
                       VerticalScrollBarVisibility="Auto" FlowDirection="LeftToRight" Padding="6"/>
            </StackPanel>
            <TextBlock Style="{StaticResource SubHeading}" Text="@@aboutLicense@@"/>
            <TextBox x:Name="LicenseBox" IsReadOnly="True" Height="280" FontFamily="Consolas" FontSize="12" Padding="6"
                     VerticalScrollBarVisibility="Auto" HorizontalScrollBarVisibility="Auto" FlowDirection="LeftToRight"/>
          </StackPanel>
        </ScrollViewer>
      </Grid>
    </Grid>

    <!-- First-run welcome -->
    <ScrollViewer x:Name="WelcomeView" Visibility="Collapsed" VerticalScrollBarVisibility="Auto" HorizontalScrollBarVisibility="Disabled">
      <StackPanel MaxWidth="620" Margin="40,40,40,32" HorizontalAlignment="Center">
        <Image x:Name="WelcomeLogo" Width="72" Height="72" HorizontalAlignment="Left" Margin="0,0,0,16" FlowDirection="LeftToRight"/>
        <TextBlock Style="{StaticResource Heading}" Text="@@welcomeTitle@@" Margin="0,0,0,6"/>
        <TextBlock Style="{StaticResource Note}" Text="@@welcomeIntro@@"/>
        <Border x:Name="WelcomeLively" Style="{StaticResource Banner}" Visibility="Collapsed" Margin="0,24,0,0">
          <StackPanel>
            <TextBlock Text="@@livelyAskInstall@@" TextWrapping="Wrap" Margin="0,0,0,12"/>
            <WrapPanel>
              <Button x:Name="WelcomeInstallLively" Style="{StaticResource Primary}" Content="@@welcomeLivelyInstall@@"/>
              <Button x:Name="WelcomeGetLively" Content="@@livelyMissingButton@@"/>
            </WrapPanel>
            <TextBlock x:Name="WelcomeLivelyStatus" TextWrapping="Wrap"/>
          </StackPanel>
        </Border>
        <TextBlock Style="{StaticResource SubHeading}" Text="@@modeGroupTitle@@"/>
        <StackPanel x:Name="WelcomeModes"/>
        <StackPanel x:Name="WelcomeStarterBox" Margin="0,24,0,0">
          <CheckBox x:Name="WelcomeStarter" IsChecked="True">
            <TextBlock x:Name="WelcomeStarterText" TextWrapping="Wrap" FontWeight="SemiBold"/>
          </CheckBox>
          <TextBlock Style="{StaticResource Note}" Text="@@welcomeStarterNote@@" Margin="22,2,0,0"/>
        </StackPanel>
        <DockPanel Margin="0,32,0,0">
          <Button x:Name="WelcomeStart" Style="{StaticResource Primary}" Content="@@welcomeStart@@" Padding="36,9"/>
          <TextBlock x:Name="WelcomeStatus" Style="{StaticResource Note}" VerticalAlignment="Center" Margin="8,0,0,8"/>
        </DockPanel>
      </StackPanel>
    </ScrollViewer>
  </Grid>
</Window>
'@

$xaml = [regex]::Replace($xaml, '@@(\w+)@@', { param($m) [Security.SecurityElement]::Escape((Get-Text $m.Groups[1].Value)) })
$window = [Windows.Markup.XamlReader]::Parse($xaml)
$ui = @{}
foreach ($m in [regex]::Matches($xaml, 'x:Name="(\w+)"')) { $ui[$m.Groups[1].Value] = $window.FindName($m.Groups[1].Value) }
if ($WsRtlLocales -contains $lang.Split('-')[0]) { $window.FlowDirection = 'RightToLeft' }

$window.Dispatcher.Add_UnhandledException({
    param($s, $e)
    Write-Log "ERROR: App: $($e.Exception.Message)"
    $e.Handled = $true
})
# Links open in the browser only when clicked, and only web addresses.
$window.AddHandler([Windows.Documents.Hyperlink]::RequestNavigateEvent, [Windows.Navigation.RequestNavigateEventHandler]{
    param($s, $e)
    if ('http', 'https' -contains $e.Uri.Scheme) { Start-Process $e.Uri.AbsoluteUri }
    $e.Handled = $true
})

$ico = Find-WsFile 'windowseat.ico' 'assets\windowseat.ico'
if ($ico) {
    try {
        $logo = [Windows.Media.Imaging.BitmapDecoder]::Create([Uri]$ico, 'None', 'OnLoad').Frames | Sort-Object PixelWidth -Descending | Select-Object -First 1
        $window.Icon = $logo
        foreach ($image in $ui.NavLogo, $ui.AboutLogo, $ui.WelcomeLogo) { $image.Source = $logo }
    } catch { Write-Log "App: logo not loaded: $($_.Exception.Message)" }
}

# ---------- helpers ----------

function ConvertTo-WsQuoted([string]$Text) { "'" + $Text.Replace("'", "''") + "'" }

# Runs PowerShell code in a separate process with no window, so this window stays responsive.
function Start-WsPowerShell([string]$Command) {
    $encoded = [Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes($Command))
    $psi = New-Object Diagnostics.ProcessStartInfo 'powershell.exe', "-NoProfile -ExecutionPolicy Bypass -EncodedCommand $encoded"
    $psi.UseShellExecute = $false
    $psi.CreateNoWindow = $true
    [Diagnostics.Process]::Start($psi)
}

# Calls $OnExit with the exit code once $Process ends, without blocking the window.
function Wait-WsProcess([Diagnostics.Process]$Process, [scriptblock]$OnExit) {
    $timer = New-Object Windows.Threading.DispatcherTimer
    $timer.Interval = [TimeSpan]::FromMilliseconds(300)
    $timer.Tag = @{ Process = $Process; OnExit = $OnExit }
    $timer.Add_Tick({
        param($s)
        if (-not $s.Tag.Process.HasExited) { return }
        $s.Stop()
        & $s.Tag.OnExit $s.Tag.Process.ExitCode
    })
    $timer.Start()
}

function Start-WsStarterPack([switch]$ShowDone) {
    $command = '& ' + (ConvertTo-WsQuoted "$PSScriptRoot\Get-StarterPack.ps1") +
               ' -Destination ' + (ConvertTo-WsQuoted (Join-Path $script:WsConfig.wallpaperFolder 'Starter pack'))
    if ($ShowDone) { $command += ' -ShowDone' }
    Start-WsPowerShell "$command; exit `$LASTEXITCODE"
}

function New-WsText([string]$Text, [string]$Style) {
    $block = New-Object Windows.Controls.TextBlock
    $block.Text = $Text
    $block.TextWrapping = 'Wrap'
    if ($Style) { $block.Style = $window.FindResource($Style) }
    $block
}

function New-WsLink([string]$Text, [string]$Url) {
    $link = New-Object Windows.Documents.Hyperlink
    [void]$link.Inlines.Add($Text)
    $link.NavigateUri = [Uri]$Url
    $link.ToolTip = $Url
    $link
}

function New-WsModeRadios($Panel) {
    $radios = [ordered]@{}
    foreach ($m in 'unlock', 'daily', 'hours', 'signin', 'manual') {
        $radio = New-Object Windows.Controls.RadioButton
        $radio.Content = New-WsText (Get-Text "mode$([char]::ToUpper($m[0]) + $m.Substring(1))")
        $radio.IsChecked = $script:WsConfig.mode -eq $m
        [void]$Panel.Children.Add($radio)
        $radios[$m] = $radio
    }
    $radios
}

function Get-WsCheckedMode($Radios) { ($Radios.GetEnumerator() | Where-Object { $_.Value.IsChecked } | Select-Object -First 1).Key }

function Update-WsLivelyBanner { $ui.LivelyBanner.Visibility = if (Find-Lively) { 'Collapsed' } else { 'Visible' } }

# ---------- navigation ----------

$pages = $ui.PageWallpapers, $ui.PageSettings, $ui.PageFindMore, $ui.PageAbout
function Show-WsPage([int]$Index) {
    for ($i = 0; $i -lt $pages.Count; $i++) { $pages[$i].Visibility = if ($i -eq $Index) { 'Visible' } else { 'Collapsed' } }
    $ui.SavedText.Text = ''
    $ui.AboutStatus.Text = ''
    if ($Index -eq 0) { Update-WsWallpaperList } else { Stop-WsPreview }
    if ($Index -eq 3) { Update-WsStarterCredits }
}
$ui.Nav.Add_SelectionChanged({ Show-WsPage $ui.Nav.SelectedIndex })

# ---------- Wallpapers page ----------

# Only the selected wallpaper plays, and only while this page is shown and the window is not minimised.
function Stop-WsPreview {
    $ui.Player.Stop()
    $ui.Player.Source = $null
    $ui.Picture.Source = $null
}

function Show-WsPreview {
    Stop-WsPreview
    $item = $ui.WallList.SelectedItem
    $ui.PreviewNote.Text = if ($item) { '' } else { Get-Text 'previewNone' }
    if (-not $item) { return }
    try {
        $uri = New-Object Uri $item.Tag
        # ponytail: a file name that doesn't survive as a URI (for example one with "#") gets no preview; it can still be set.
        if ($uri.LocalPath -ne $item.Tag) { throw "Not a usable URI: $($item.Tag)" }
        if ($WsVideoExtensions -contains [IO.Path]::GetExtension($item.Tag)) {
            $ui.Player.Source = $uri
            $ui.Player.Play()
        } else {
            $bitmap = New-Object Windows.Media.Imaging.BitmapImage
            $bitmap.BeginInit()
            $bitmap.UriSource = $uri
            $bitmap.CacheOption = 'OnLoad'   # don't keep the file locked
            $bitmap.DecodePixelWidth = 960
            $bitmap.EndInit()
            $ui.Picture.Source = $bitmap
        }
    } catch {
        Write-Log "App: no preview: $($_.Exception.Message)"
        $ui.PreviewNote.Text = Get-Text 'previewFailed'
    }
}

function Update-WsButtons {
    $ui.SetNow.IsEnabled = $ui.WallList.SelectedItem -and -not $script:WsBusy
    $ui.ChangeNow.IsEnabled = $ui.WallList.Items.Count -gt 0 -and -not $script:WsBusy
}

function Get-WsListKey {
    $folder = $script:WsConfig.wallpaperFolder
    $found = if (Test-Path -LiteralPath $folder -PathType Container) { Get-WallpaperFiles $folder }
    "$folder|$(@($found) -join '|')"
}

function Update-WsWallpaperList {
    $folder = $script:WsConfig.wallpaperFolder
    $selected = if ($ui.WallList.SelectedItem) { $ui.WallList.SelectedItem.Tag }
    $found = @()
    if (Test-Path -LiteralPath $folder -PathType Container) {
        $found = Get-WallpaperFiles $folder   # always an array; @() around it would wrap an empty one into one item
        $ui.FolderCount.Text = if ($found.Count -eq 1) { Get-Text 'folderCountOne' } else { Get-Text 'folderCount' $found.Count }
    } else { $ui.FolderCount.Text = Get-Text 'folderMissing' }
    $ui.FolderPath.Text = $folder
    $ui.FolderPath.ToolTip = $folder
    $script:WsListKey = "$folder|$($found -join '|')"

    $ui.WallList.Items.Clear()
    foreach ($relative in $found) {
        $item = New-Object Windows.Controls.ListBoxItem
        $item.Tag = Join-Path $folder $relative
        $item.Padding = '10,7'
        $lines = New-Object Windows.Controls.StackPanel
        $name = New-WsText ([IO.Path]::GetFileName($relative))
        $name.TextWrapping = 'NoWrap'
        $name.TextTrimming = 'CharacterEllipsis'
        [void]$lines.Children.Add($name)
        $subfolder = Split-Path -Parent $relative
        if ($subfolder) {
            $sub = New-WsText $subfolder 'Note'
            $sub.FontSize = 12
            [void]$lines.Children.Add($sub)
        }
        $item.Content = $lines
        [void]$ui.WallList.Items.Add($item)
        if ($item.Tag -eq $selected) { $ui.WallList.SelectedItem = $item }
    }
    if (-not $ui.WallList.SelectedItem) { Show-WsPreview }

    $empty = $found.Count -eq 0
    $ui.EmptyPanel.Visibility = if ($empty) { 'Visible' } else { 'Collapsed' }
    $ui.ListArea.Visibility = if ($empty) { 'Collapsed' } else { 'Visible' }
    $ui.Starter.Visibility = if ($script:WsReleaseMb -and -not (Test-StarterPackComplete $folder)) { 'Visible' } else { 'Collapsed' }
    Update-WsButtons
}

function Invoke-WsRotation([string]$Path) {
    $script:WsBusy = $true
    Update-WsButtons
    $ui.WallStatus.Text = Get-Text 'changing'
    $command = '& ' + (ConvertTo-WsQuoted "$PSScriptRoot\Rotate.ps1")
    if ($Path) { $command += ' -File ' + (ConvertTo-WsQuoted $Path) }
    Wait-WsProcess (Start-WsPowerShell "$command; exit `$LASTEXITCODE") {
        param($code)
        $script:WsBusy = $false
        Update-WsButtons
        $ui.WallStatus.Text = if ($code -eq 0) { Get-Text 'changeDone' } else { Get-Text 'changeFailed' (Get-Text 'aboutLink') (Get-Text 'openLogLink') }
    }
}

$ui.WallList.Add_SelectionChanged({ Show-WsPreview; Update-WsButtons })
$ui.Player.Add_MediaEnded({ $ui.Player.Position = [TimeSpan]::Zero; $ui.Player.Play() })
$ui.Player.Add_MediaFailed({
    param($s, $e)
    Write-Log "App: no preview: $($e.ErrorException.Message)"
    Stop-WsPreview
    $ui.PreviewNote.Text = Get-Text 'previewFailed'
})
$window.Add_StateChanged({
    if (-not $ui.Player.Source) { return }
    if ($window.WindowState -eq 'Minimized') { $ui.Player.Pause() } else { $ui.Player.Play() }
})
# Files added or removed in Explorer show up when the user comes back to the window.
$window.Add_Activated({
    if ($ui.MainView.Visibility -eq 'Visible' -and $ui.PageWallpapers.Visibility -eq 'Visible' -and (Get-WsListKey) -ne $script:WsListKey) { Update-WsWallpaperList }
})

$ui.SetNow.Add_Click({ Invoke-WsRotation $ui.WallList.SelectedItem.Tag })
$ui.ChangeNow.Add_Click({ Invoke-WsRotation })
$ui.EmptyFindMore.Add_Click({ $ui.Nav.SelectedIndex = 2 })
$ui.OpenFolder.Add_Click({
    [void][IO.Directory]::CreateDirectory($script:WsConfig.wallpaperFolder)
    Start-Process -FilePath $script:WsConfig.wallpaperFolder
})
$ui.ChooseFolder.Add_Click({
    $dialog = New-Object Windows.Forms.FolderBrowserDialog
    $dialog.Description = Get-Text 'chooseFolderDescription'
    $dialog.ShowNewFolderButton = $true
    if (Test-Path -LiteralPath $script:WsConfig.wallpaperFolder) { $dialog.SelectedPath = $script:WsConfig.wallpaperFolder }
    # A WinForms dialog needs a WinForms owner to stay in front of this window.
    $owner = New-Object Windows.Forms.NativeWindow
    $owner.AssignHandle((New-Object Windows.Interop.WindowInteropHelper $window).Handle)
    try { $chosen = $dialog.ShowDialog($owner) -eq 'OK' } finally { $owner.ReleaseHandle() }
    if (-not $chosen) { return }
    $config = Get-Config
    $config.wallpaperFolder = $dialog.SelectedPath
    Save-Config $config
    $script:WsConfig = $config
    Set-WsShortcuts $config.wallpaperFolder
    Write-Log "App: wallpaper folder changed to $($config.wallpaperFolder)"
    Update-WsWallpaperList
})
if ($script:WsReleaseMb) { $ui.Starter.Content = Get-Text 'starterButton' $script:WsReleaseMb }
$ui.Starter.Add_Click({
    $ui.Starter.IsEnabled = $false
    Wait-WsProcess (Start-WsStarterPack -ShowDone) { $ui.Starter.IsEnabled = $true; Update-WsWallpaperList }
})

# ---------- Settings page ----------

$script:ModeRadios = New-WsModeRadios $ui.ModeList
[void]$ui.ModeList.Children.Remove($ui.DailyTimeRow)
[void]$ui.ModeList.Children.Remove($ui.HoursRow)
$ui.ModeList.Children.Insert(2, $ui.DailyTimeRow)   # right under "Once a day"
$ui.ModeList.Children.Insert(4, $ui.HoursRow)       # right under "Every few hours"
$ui.DailyHour.ItemsSource = 0..23
$ui.DailyMinute.ItemsSource = 0, 15, 30, 45
if (-not (Test-WsDailyTime $script:WsConfig.dailyTime)) { $script:WsConfig.dailyTime = '09:00' }
$dailyParts = $script:WsConfig.dailyTime.Split(':')
$ui.DailyHour.SelectedItem = [int]$dailyParts[0]
$nearestMinute = 0, 15, 30, 45 | Sort-Object { [math]::Abs($_ - [int]$dailyParts[1]) } | Select-Object -First 1
$ui.DailyMinute.SelectedItem = $nearestMinute
$ui.Hours.ItemsSource = 1..24
$ui.Hours.SelectedItem = [int]$script:WsConfig.intervalHours
$syncModeRows = {
    $ui.DailyTimeRow.Visibility = if ($script:ModeRadios['daily'].IsChecked) { 'Visible' } else { 'Collapsed' }
    $ui.HoursRow.Visibility = if ($script:ModeRadios['hours'].IsChecked) { 'Visible' } else { 'Collapsed' }
}
foreach ($radio in $script:ModeRadios.Values) { $radio.Add_Checked($syncModeRows) }
& $syncModeRows

$ui.OrderShuffle.IsChecked = $script:WsConfig.order -eq 'shuffle'
$ui.OrderSequential.IsChecked = $script:WsConfig.order -eq 'sequential'
if ([Windows.Forms.Screen]::AllScreens.Length -gt 1) {
    $ui.ScreensSection.Visibility = 'Visible'
    $ui.ScreensSame.IsChecked = $script:WsConfig.screens -eq 'same'
    $ui.ScreensDifferent.IsChecked = $script:WsConfig.screens -eq 'different'
}

$languages = @([pscustomobject]@{ Code = 'auto'; Name = Get-Text 'languageAuto' })
$localeDir = "$PSScriptRoot\locales", "$PSScriptRoot\..\locales" | Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1
if ($localeDir) {
    foreach ($json in Get-ChildItem -LiteralPath $localeDir -Filter '*.json' | Sort-Object Name) {
        $code = [IO.Path]::GetFileNameWithoutExtension($json.Name)
        $data = Read-Json $json.FullName
        $languages += [pscustomobject]@{ Code = $code; Name = $(if ($data -and $data._language) { $data._language } else { $code }) }
    }
}
foreach ($l in $languages) {
    $entry = New-Object Windows.Controls.ComboBoxItem
    $entry.Content = $l.Name
    $entry.Tag = $l.Code
    [void]$ui.Language.Items.Add($entry)
    if ($l.Code -eq $script:WsConfig.language) { $ui.Language.SelectedItem = $entry }
}
if (-not $ui.Language.SelectedItem) { $ui.Language.SelectedIndex = 0 }

$ui.Save.Add_Click({
    $config = Get-Config
    $config.mode = Get-WsCheckedMode $script:ModeRadios
    $config.intervalHours = [int]$ui.Hours.SelectedItem
    $config.dailyTime = '{0:D2}:{1:D2}' -f [int]$ui.DailyHour.SelectedItem, [int]$ui.DailyMinute.SelectedItem
    $config.order = if ($ui.OrderSequential.IsChecked) { 'sequential' } else { 'shuffle' }
    if ($ui.ScreensSection.Visibility -eq 'Visible') { $config.screens = if ($ui.ScreensDifferent.IsChecked) { 'different' } else { 'same' } }
    $config.paused = $false
    $languageChanged = $config.language -ne $ui.Language.SelectedItem.Tag
    $config.language = $ui.Language.SelectedItem.Tag
    Save-Config $config
    $script:WsConfig = $config
    Set-WindowseatSchedule -Mode $config.mode -IntervalHours $config.intervalHours -DailyTime $config.dailyTime
    Write-Log "App: settings saved: mode=$($config.mode) intervalHours=$($config.intervalHours) dailyTime=$($config.dailyTime) order=$($config.order) screens=$($config.screens) language=$($config.language)"
    if ($languageChanged) {
        # Every text was filled in once at startup, so reopen in the new language; the shortcut names follow it too.
        $script:WsTexts = $null
        Set-WsShortcuts $config.wallpaperFolder
        $script:WsRestart = $true
        $window.Close()
        return
    }
    $ui.SavedText.Text = Get-Text 'settingsSaved'
})

# ---------- Find more wallpapers page ----------

function Add-WsOnlineButton($Panel, [string]$DocName) {
    $button = New-Object Windows.Controls.Button
    $button.Content = Get-Text 'findMoreOnline'
    $button.HorizontalAlignment = 'Left'
    $button.Tag = "$WsGithubPage/blob/main/docs/$DocName"
    $button.Add_Click({ param($s) Start-Process $s.Tag })
    [void]$Panel.Children.Add($button)
}

$sitesDoc = Find-WsFile 'wallpaper-sites.md' 'docs\wallpaper-sites.md'
if ($sitesDoc) {
    $markdown = Get-Content -LiteralPath $sitesDoc -Raw -Encoding UTF8
    $intro = New-WsText (Get-Text 'findMoreSitesIntro')
    $intro.Margin = '0,0,0,16'
    [void]$ui.SitesPanel.Children.Add($intro)
    $safe = New-Object Windows.Controls.Border
    $safe.Style = $window.FindResource('Banner')
    $safe.Margin = '0,0,0,20'
    $safeLines = New-Object Windows.Controls.StackPanel
    $safeTitle = New-WsText (Get-Text 'findMoreStaySafe')
    $safeTitle.FontWeight = 'SemiBold'
    $safeTitle.Margin = '0,0,0,6'
    [void]$safeLines.Children.Add($safeTitle)
    foreach ($bullet in Get-WsMarkdownBullets $markdown 'Stay safe') { [void]$safeLines.Children.Add((New-WsText "•  $bullet")) }
    $safe.Child = $safeLines
    [void]$ui.SitesPanel.Children.Add($safe)
    foreach ($row in @(Get-WsMarkdownRows $markdown)) {
        $link = Get-WsMarkdownLink $row[0]
        if (-not $link) { continue }
        $card = New-Object Windows.Controls.Border
        $card.BorderBrush = '#E5E5E5'
        $card.BorderThickness = '1'
        $card.CornerRadius = '6'
        $card.Padding = '16,12'
        $card.Margin = '0,0,0,10'
        $lines = New-Object Windows.Controls.StackPanel
        $title = New-Object Windows.Controls.TextBlock
        $title.FontSize = 16
        $title.FontWeight = 'SemiBold'
        [void]$title.Inlines.Add((New-WsLink $link.Text $link.Url))
        [void]$lines.Children.Add($title)
        if ($row.Count -gt 1) { [void]$lines.Children.Add((New-WsText ($row[1] -replace '\*\*', ''))) }
        if ($row.Count -gt 2) { [void]$lines.Children.Add((New-WsText ($row[2] -replace '\*\*', '') 'Note')) }
        $card.Child = $lines
        [void]$ui.SitesPanel.Children.Add($card)
    }
} else { Add-WsOnlineButton $ui.SitesPanel 'wallpaper-sites.md' }

$recsDoc = Find-WsFile 'my-recommendations.md' 'docs\my-recommendations.md'
if ($recsDoc) {
    $intro = New-WsText (Get-Text 'findMoreRecsIntro')
    $intro.Margin = '0,0,0,16'
    [void]$ui.RecsPanel.Children.Add($intro)
    foreach ($row in @(Get-WsMarkdownRows (Get-Content -LiteralPath $recsDoc -Raw -Encoding UTF8))) {
        $link = if ($row.Count -gt 1) { Get-WsMarkdownLink $row[1] }
        if (-not $link) { continue }
        $line = New-Object Windows.Controls.DockPanel
        $line.Margin = '0,0,0,2'
        $site = New-Object Windows.Controls.TextBlock
        $site.Margin = '16,6,0,6'
        [void]$site.Inlines.Add((New-WsLink $link.Text $link.Url))
        [Windows.Controls.DockPanel]::SetDock($site, 'Right')
        [void]$line.Children.Add($site)
        $title = New-WsText $row[0]
        $title.Margin = '0,6,0,6'
        [void]$line.Children.Add($title)
        $rule = New-Object Windows.Controls.Border
        $rule.BorderBrush = '#EEEEEE'
        $rule.BorderThickness = '0,0,0,1'
        $rule.Child = $line
        [void]$ui.RecsPanel.Children.Add($rule)
    }
} else { Add-WsOnlineButton $ui.RecsPanel 'my-recommendations.md' }

# ---------- About page ----------

$version = $null
$versionFile = Find-WsFile 'VERSION' 'VERSION'
if ($versionFile) { $version = (Get-Content -LiteralPath $versionFile -Raw).Trim() }
if (-not $version) { $version = Get-Text 'aboutDevBuild' }
$ui.AboutVersion.Text = Get-Text 'aboutVersion' $version
$ui.AboutMadeBy.Text = Get-Text 'aboutMadeBy' 'Saad Agaria'
$ui.GithubLink.NavigateUri = $WsGithubPage
[void]$ui.GithubLink.Inlines.Add($WsGithubPage)
$ui.LivelyLink.NavigateUri = 'https://github.com/rocksdanister/lively'
[void]$ui.LivelyLink.Inlines.Add('https://github.com/rocksdanister/lively')
$ui.AboutCreditRecs.Text = Get-Text 'aboutCreditRecs' (Get-Text 'findMoreRecs')
$ui.LicenseBox.Text = (@('NOTICE', 'LICENSE') | ForEach-Object { Find-WsFile $_ $_ } | Where-Object { $_ } |
                       ForEach-Object { (Get-Content -LiteralPath $_ -Raw -Encoding UTF8).Trim() }) -join "`r`n`r`n`r`n"

function Update-WsStarterCredits {
    $credits = Join-Path $script:WsConfig.wallpaperFolder 'Starter pack\credits.txt'
    $found = Test-Path -LiteralPath $credits -PathType Leaf
    $ui.StarterCredits.Visibility = if ($found) { 'Visible' } else { 'Collapsed' }
    if ($found) { $ui.StarterCreditsBox.Text = (Get-Content -LiteralPath $credits -Raw -Encoding UTF8).Trim() }
}

$ui.OpenLog.Add_Click({
    if (Test-Path -LiteralPath $WsLogPath) { Start-Process notepad.exe -ArgumentList "`"$WsLogPath`"" }
    else { $ui.AboutStatus.Text = Get-Text 'noLogYet' }
})
$ui.BannerGetLively.Add_Click({ Start-Process $WsLivelyPage })

# ---------- first-run welcome ----------

$script:WelcomeRadios = New-WsModeRadios $ui.WelcomeModes
if ($script:WsReleaseMb -and -not (Test-StarterPackComplete $script:WsConfig.wallpaperFolder)) {
    $ui.WelcomeStarterText.Text = Get-Text 'welcomeStarter' $script:WsReleaseMb
} else {
    $ui.WelcomeStarterBox.Visibility = 'Collapsed'
    $ui.WelcomeStarter.IsChecked = $false
}
if (-not (Find-LivelyInstall)) {
    $ui.WelcomeLively.Visibility = 'Visible'
    if (-not (Get-Command winget.exe -ErrorAction SilentlyContinue)) { $ui.WelcomeInstallLively.Visibility = 'Collapsed' }
}
$ui.WelcomeGetLively.Add_Click({ Start-Process $WsLivelyPage })
$ui.WelcomeInstallLively.Add_Click({
    $ui.WelcomeInstallLively.IsEnabled = $false
    $ui.WelcomeStart.IsEnabled = $false
    $ui.WelcomeLivelyStatus.Text = Get-Text 'welcomeLivelyInstalling'
    $command = '. ' + (ConvertTo-WsQuoted "$PSScriptRoot\Install.ps1") + '; $lively = Install-WsLively; if (-not $lively) { exit 1 }; Initialize-WsLively $lively; exit 0'
    Wait-WsProcess (Start-WsPowerShell $command) {
        param($code)
        $ui.WelcomeStart.IsEnabled = $true
        if ($code -eq 0) {
            $ui.WelcomeInstallLively.Visibility = 'Collapsed'
            $ui.WelcomeGetLively.Visibility = 'Collapsed'
            $ui.WelcomeLivelyStatus.Text = Get-Text 'welcomeLivelyDone'
        } else {
            $ui.WelcomeInstallLively.IsEnabled = $true
            $ui.WelcomeLivelyStatus.Text = Get-Text 'welcomeLivelyFailed' (Get-Text 'livelyMissingButton')
        }
    }
})

# welcomeDone is saved before the rotation starts, because Rotate.ps1 rewrites state.json when it finishes.
function Complete-WsWelcome {
    $state = Get-State
    $state.welcomeDone = $true
    Save-State $state
    Write-Log 'App: welcome finished'
    $ui.WelcomeView.Visibility = 'Collapsed'
    $ui.MainView.Visibility = 'Visible'
    Update-WsLivelyBanner
    $ui.Nav.SelectedIndex = 0
    if ($ui.WallList.Items.Count -gt 0) { Invoke-WsRotation }
}

$ui.WelcomeStart.Add_Click({
    $ui.WelcomeStart.IsEnabled = $false
    $ui.WelcomeInstallLively.IsEnabled = $false
    $ui.WelcomeStatus.Text = Get-Text 'welcomeWorking'
    $config = Get-Config
    $config.mode = Get-WsCheckedMode $script:WelcomeRadios
    $config.paused = $false
    Save-Config $config
    $script:WsConfig = $config
    foreach ($m in $script:ModeRadios.Keys) { $script:ModeRadios[$m].IsChecked = $m -eq $config.mode }
    Set-WindowseatSchedule -Mode $config.mode -IntervalHours $config.intervalHours -DailyTime $config.dailyTime
    Write-Log "App: welcome: mode=$($config.mode) dailyTime=$($config.dailyTime) starterPack=$($ui.WelcomeStarter.IsChecked)"
    if ($ui.WelcomeStarter.IsChecked) { Wait-WsProcess (Start-WsStarterPack) { Complete-WsWelcome } } else { Complete-WsWelcome }
})

# ---------- run ----------

# A deleted config.json means starting over, so the welcome comes back too.
if ((Get-State).welcomeDone -eq $true -and (Test-Path -LiteralPath $WsConfigPath)) {
    $ui.MainView.Visibility = 'Visible'
    Update-WsLivelyBanner
    $ui.Nav.SelectedIndex = 0
} else { $ui.WelcomeView.Visibility = 'Visible' }

$window.Add_Closed({ Stop-WsPreview })
[void]$window.ShowDialog()
$mutex.ReleaseMutex()
$mutex.Dispose()
if ($script:WsRestart) {
    Start-Process -FilePath (Join-Path $env:SystemRoot 'System32\conhost.exe') -ArgumentList '--headless', 'powershell.exe', '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "`"$PSCommandPath`""
}
