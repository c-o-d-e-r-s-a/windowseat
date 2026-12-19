# The WindowSeat app (WPF): Wallpapers, Settings, Find more wallpapers, About, and a first-run welcome. Launched via
# conhost --headless (see Install.ps1's Set-WsShortcuts), so there is no console: errors show in the window or the log.
# It runs only while its window is open; the scheduled task does the rotating.

if ($ExecutionContext.SessionState.LanguageMode -eq 'ConstrainedLanguage') {
    # On first Store launch even the data folder may not exist yet. Write-Log needs full language mode.
    $data = Join-Path $env:LOCALAPPDATA 'Windowseat'
    if (-not (Test-Path -LiteralPath $data)) {
        New-Item -Path $env:LOCALAPPDATA -Name 'Windowseat' -ItemType Directory -ErrorAction SilentlyContinue | Out-Null
    }
    $reparsePoint = 0x400
    $folder = Get-Item -LiteralPath $data -Force -ErrorAction SilentlyContinue
    if ($folder.PSIsContainer -and -not ($folder.Attributes -band $reparsePoint)) {
        $log = Join-Path $data 'windowseat.log'
        $file = Get-Item -LiteralPath $log -Force -ErrorAction SilentlyContinue
        if (-not $file -or (-not $file.PSIsContainer -and -not ($file.Attributes -band $reparsePoint) -and $file.Length -lt 1MB)) {
            Add-Content -LiteralPath $log -Encoding UTF8 -Value 'WindowSeat cannot open WPF in Constrained Language Mode.'
        }
    }
    exit 1
}

. "$PSScriptRoot\Common.ps1"
. "$PSScriptRoot\Schedule.ps1"   # Set-WindowseatSchedule
. "$PSScriptRoot\Rotate.ps1"     # Get-WallpaperFiles
. "$PSScriptRoot\Install.ps1"    # Set-WsShortcuts, Initialize-WsLively
# Dot-sourcing those rebinds their parameter names in this scope, so never use $Auto, $File, $Mode, $IntervalHours, $Silent, $StarterPack or $FromPackage here.

$WsGithubPage = 'https://github.com/c-o-d-e-r-s-a/windowseat'
$WsRtlLocales = 'ar', 'he', 'fa', 'ur'
$WsVideoExtensions = '.mp4', '.webm', '.mkv', '.mov', '.avi', '.wmv'

# Bundled files sit next to the scripts once installed; in the repo they are at $RepoPath.
function Find-WsFile([string]$Name, [string]$RepoPath) {
    "$PSScriptRoot\$Name", "$PSScriptRoot\..\$RepoPath" | Where-Object { Test-Path -LiteralPath $_ -PathType Leaf } | Select-Object -First 1
}

# The cells of each Markdown table row in $Text, without the header and separator rows.
# ponytail: assumes one table per file and no "|" inside cells, which holds for docs/*.md.
function Get-WsMarkdownRows([string]$Text) {
    if ($Text.Length -gt 256KB) { return }
    $Text -split "`r?`n" | Where-Object { $_.Length -le 4096 -and $_ -match '^\|.*\|\s*$' } | Select-Object -Skip 2 -First 256 |
        ForEach-Object { ,@($_.Trim().Trim('|').Split('|') | ForEach-Object { $_.Trim() }) }
}

# The "- " bullets under "## $Heading", without bold and code marks.
function Get-WsMarkdownBullets([string]$Text, [string]$Heading) {
    if ($Text.Length -gt 256KB) { return }
    $inSection = $false
    foreach ($line in $Text -split "`r?`n") {
        if ($line.Length -gt 4096) { continue }
        if ($line -match '^##\s') { $inSection = $line -match "^##\s+$([regex]::Escape($Heading))\s*$"; continue }
        if ($inSection -and $line -match '^\s*-\s+(.+)$') { $Matches[1] -replace '\*\*|`', '' }
    }
}

# The first [text](http...) link in $Cell, or $null.
function Get-WsMarkdownLink([string]$Cell) {
    if ($Cell.Length -le 4096 -and $Cell -match '\A\[([^\[\]]+)\]\((https?://[^)\s]+)\)\z') {
        if (Test-WsWebUrl $Matches[2]) { [pscustomobject]@{ Text = $Matches[1]; Url = $Matches[2] } }
    }
}

function Test-WsWebUrl([string]$Url) {
    $uri = $null
    $Url -match '\Ahttps?://[^\s\\"<>]+\z' -and [Uri]::TryCreate($Url, 'Absolute', [ref]$uri) -and
        $uri.IsWellFormedOriginalString() -and $uri.Host -and -not $uri.UserInfo
}

function Open-WsWebPage([string]$Url) {
    if (Test-WsWebUrl $Url) { Start-Process -FilePath $Url }
}

function Read-WsPage([string]$Path) {
    if (-not $Path) { return }
    $path = [IO.Path]::GetFullPath($Path)
    if ((Test-WsLocalPath $path) -and [IO.FileInfo]::new($path).Length -le 256KB) {
        Get-Content -LiteralPath $path -Raw -Encoding UTF8 -ErrorAction SilentlyContinue
    }
}

function Get-WsPreviewUri([string]$Path) {
    if (-not (Test-WsLocalPath $Path) -or -not [IO.File]::Exists($Path)) { throw 'Local preview unavailable' }
    $uri = [Uri]::new($Path, [UriKind]::Absolute)
    if (-not $uri.IsFile -or $uri.IsUnc -or $uri.LocalPath -cne $Path) { throw 'Invalid local preview URI' }
    $uri
}

function Start-WsPowerShell([string]$Script, [string[]]$Arguments) {
    $line = "-NoProfile -ExecutionPolicy Bypass -File `"$Script`""
    foreach ($a in $Arguments) {
        if ($a -in '-File','-Destination','-ShowDone') { $line += " $a" }
        elseif ((Test-WsLocalPath $a -AllowMissing) -and -not $a.EndsWith('\')) { $line += " `"$a`"" }
        else { throw 'Invalid WindowSeat argument' }
    }
    $psi = [Diagnostics.ProcessStartInfo]::new($WsPowerShell, $line)
    $psi.UseShellExecute = $false
    $psi.CreateNoWindow = $true
    [Diagnostics.Process]::Start($psi)
}

if ($MyInvocation.InvocationName -eq '.') { return }

# A second launch while the window is open does nothing.
$mutex = New-Object System.Threading.Mutex($false, 'Local\WindowseatApp')
try { $owned = $mutex.WaitOne(0) } catch [System.Threading.AbandonedMutexException] { $owned = $true }
if (-not $owned) { exit 0 }

foreach ($assembly in 'PresentationFramework','PresentationCore','WindowsBase') {
    [void][Reflection.Assembly]::Load("$assembly, Version=4.0.0.0, Culture=neutral, PublicKeyToken=31bf3856ad364e35")
}
[void][Reflection.Assembly]::Load('System.Windows.Forms, Version=4.0.0.0, Culture=neutral, PublicKeyToken=b77a5c561934e089')

# MSIX (Store) build: App.ps1 runs from the package every launch, so sync %LOCALAPPDATA%\Programs\Windowseat before anything
# else (once per process, not once per window rebuild). Package identity is dropped by the time PowerShell starts (Task 11),
# so detection is by path, not by the running process. A copy outside the package (Inno/winget) finds no matching package
# here and skips this entirely.
# Check package sync only when not already running from the stable %LOCALAPPDATA%\Programs\Windowseat copy.
$script:WsPackage = $null
if ([IO.Path]::GetFullPath($PSScriptRoot).TrimEnd('\') -ne $WsInstallDir) {
    try { $script:WsPackage = Get-WsPackage } catch {
        Write-Log 'App: package lookup unavailable; skipped sync'
    }
}
if (Test-WsRunningFromPackage $PSScriptRoot $script:WsPackage) {
    Write-Log "App: running from the MSIX package ($($script:WsPackage.PackageFamilyName) $($script:WsPackage.Version)); syncing program files"
    $sync = Start-Process -FilePath $WsPowerShell -Wait -PassThru -WindowStyle Hidden `
        -ArgumentList '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "`"$PSScriptRoot\Install.ps1`"", '-FromPackage'
    Write-Log "App: package sync exited with code $($sync.ExitCode)"
}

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
        Title="@@appName@@" Width="1060" Height="720" MinWidth="640" MinHeight="440"
        WindowStartupLocation="CenterScreen" FontSize="14" Background="#FFFFFF" UseLayoutRounding="True">
  <Window.Resources>
    <!--THEME-->
    <SolidColorBrush x:Key="Muted" Color="#5F5F5F"/>
    <SolidColorBrush x:Key="Accent" Color="#E85D04"/>
    <Style TargetType="Button">
      <Setter Property="Padding" Value="16,7"/>
      <Setter Property="Margin" Value="0,0,8,8"/>
      <Setter Property="Background" Value="#F9FAFC"/>
      <Setter Property="Foreground" Value="#1A1A1A"/>
      <Setter Property="BorderBrush" Value="#CDD1D8"/>
      <Setter Property="BorderThickness" Value="1"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Button">
            <Border x:Name="Bd" Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}"
                    BorderThickness="{TemplateBinding BorderThickness}" CornerRadius="6" Padding="{TemplateBinding Padding}">
              <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center" RecognizesAccessKey="True"/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="Bd" Property="Opacity" Value="0.85"/></Trigger>
              <Trigger Property="IsKeyboardFocused" Value="True"><Setter TargetName="Bd" Property="BorderBrush" Value="{DynamicResource {x:Static SystemColors.WindowTextBrushKey}}"/></Trigger>
              <Trigger Property="IsEnabled" Value="False"><Setter TargetName="Bd" Property="Opacity" Value="0.45"/></Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
    <Style x:Key="Primary" TargetType="Button" BasedOn="{StaticResource {x:Type Button}}">
      <Setter Property="Background" Value="{StaticResource Accent}"/>
      <Setter Property="Foreground" Value="White"/>
      <Setter Property="BorderBrush" Value="{StaticResource Accent}"/>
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
    <!-- Shows nothing itself; it only gives a screen reader the group name for the radio buttons inside. -->
    <Style x:Key="PlainGroup" TargetType="GroupBox">
      <Setter Property="BorderThickness" Value="0"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="GroupBox"><ContentPresenter/></ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
    <Style TargetType="ListBox"><Setter Property="Background" Value="#FFFFFF"/></Style>
    <Style TargetType="TextBox"><Setter Property="Background" Value="#FFFFFF"/><Setter Property="Foreground" Value="#1A1A1A"/><Setter Property="BorderBrush" Value="#CDD1D8"/></Style>
    <Style TargetType="ComboBox"><Setter Property="Foreground" Value="#1A1A1A"/></Style>
    <Style TargetType="TabItem"><Setter Property="Foreground" Value="#1A1A1A"/></Style>
    <Style x:Key="FindMoreTabItem" TargetType="TabItem">
      <Setter Property="Foreground" Value="#1A1A1A"/>
      <Setter Property="Padding" Value="12,8"/>
      <Setter Property="Margin" Value="0,0,6,0"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="TabItem">
            <Border x:Name="Bd" Background="Transparent" CornerRadius="4" Padding="{TemplateBinding Padding}">
              <ContentPresenter ContentSource="Header" VerticalAlignment="Center" HorizontalAlignment="Center"/>
            </Border>
            <ControlTemplate.Triggers>
              <MultiTrigger>
                <MultiTrigger.Conditions>
                  <Condition Property="IsSelected" Value="False"/>
                  <Condition Property="IsMouseOver" Value="True"/>
                </MultiTrigger.Conditions>
                <Setter TargetName="Bd" Property="Background" Value="#E6E9EE"/>
              </MultiTrigger>
              <Trigger Property="IsSelected" Value="True">
                <Setter TargetName="Bd" Property="Background" Value="{StaticResource Accent}"/>
                <Setter Property="Foreground" Value="White"/>
                <Setter Property="FontWeight" Value="SemiBold"/>
              </Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
    <Style TargetType="Hyperlink"><Setter Property="Foreground" Value="#0B5CAD"/></Style>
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
              <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="Bd" Property="Background" Value="#E6E9EE"/></Trigger>
              <Trigger Property="IsSelected" Value="True">
                <Setter TargetName="Bd" Property="Background" Value="#FFE8D4"/>
                <Setter Property="FontWeight" Value="SemiBold"/>
              </Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
    <Style x:Key="Card" TargetType="Border">
      <Setter Property="Background" Value="#FBFCFD"/>
      <Setter Property="BorderBrush" Value="#E3E6EB"/>
      <Setter Property="BorderThickness" Value="1"/>
      <Setter Property="CornerRadius" Value="6"/>
      <Setter Property="Padding" Value="16,12"/>
      <Setter Property="Margin" Value="0,0,0,12"/>
    </Style>
    <Style x:Key="CardButton" TargetType="Button" BasedOn="{StaticResource {x:Type Button}}">
      <Setter Property="Background" Value="#FBFCFD"/>
      <Setter Property="BorderBrush" Value="#E3E6EB"/>
      <Setter Property="Padding" Value="14,10"/>
      <Setter Property="Margin" Value="0,0,0,6"/>
      <Setter Property="HorizontalContentAlignment" Value="Stretch"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Button">
            <Border x:Name="Bd" Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}"
                    BorderThickness="1" CornerRadius="6" Padding="{TemplateBinding Padding}">
              <ContentPresenter HorizontalAlignment="{TemplateBinding HorizontalContentAlignment}" VerticalAlignment="Center"/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="Bd" Property="Background" Value="#EEF0F4"/></Trigger>
              <Trigger Property="IsKeyboardFocused" Value="True"><Setter TargetName="Bd" Property="BorderBrush" Value="{DynamicResource {x:Static SystemColors.WindowTextBrushKey}}"/></Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
    <Style x:Key="ChipButton" TargetType="Button">
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Padding" Value="12,3"/>
      <Setter Property="Margin" Value="0,0,8,6"/>
      <Setter Property="BorderThickness" Value="2"/>
      <Setter Property="BorderBrush" Value="Transparent"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Button">
            <Border x:Name="Bd" Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}"
                    BorderThickness="{TemplateBinding BorderThickness}" CornerRadius="14" Padding="{TemplateBinding Padding}">
              <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="Bd" Property="Opacity" Value="0.85"/></Trigger>
              <Trigger Property="IsKeyboardFocused" Value="True"><Setter TargetName="Bd" Property="BorderBrush" Value="{DynamicResource {x:Static SystemColors.WindowTextBrushKey}}"/></Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
    <Style x:Key="RowItem" TargetType="ListBoxItem">
      <Setter Property="Padding" Value="10,7"/>
      <Setter Property="AutomationProperties.Name" Value="{Binding AccessibleName}"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="ListBoxItem">
            <Border x:Name="Bd" Background="Transparent" CornerRadius="4" Margin="4,2" Padding="{TemplateBinding Padding}">
              <ContentPresenter/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="Bd" Property="Background" Value="#EEF0F4"/></Trigger>
              <Trigger Property="IsSelected" Value="True"><Setter TargetName="Bd" Property="Background" Value="#FFE8D4"/></Trigger>
              <Trigger Property="IsKeyboardFocused" Value="True"><Setter TargetName="Bd" Property="BorderBrush" Value="{StaticResource Accent}"/><Setter TargetName="Bd" Property="BorderThickness" Value="1"/></Trigger>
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

      <Border Background="#F1F3F6" BorderBrush="#E3E6EB" BorderThickness="0,0,1,0">
        <DockPanel Margin="12,20,12,16">
          <StackPanel DockPanel.Dock="Top" Orientation="Horizontal" Margin="8,0,8,24">
            <Image x:Name="NavLogo" Width="32" Height="32" FlowDirection="LeftToRight" AutomationProperties.IsOffscreenBehavior="Offscreen"/>
            <TextBlock Text="@@appName@@" FontSize="18" FontWeight="SemiBold" VerticalAlignment="Center" Margin="10,0,0,0"/>
          </StackPanel>
          <ListBox x:Name="Nav" Background="Transparent" BorderThickness="0" ItemContainerStyle="{StaticResource NavItem}"
                   ScrollViewer.HorizontalScrollBarVisibility="Disabled" AutomationProperties.Name="@@appName@@">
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
            <ListBox x:Name="WallList" BorderBrush="#E3E6EB" ItemContainerStyle="{StaticResource RowItem}"
                     ScrollViewer.HorizontalScrollBarVisibility="Disabled" AutomationProperties.Name="@@navWallpapers@@"
                     VirtualizingPanel.IsVirtualizing="True" VirtualizingPanel.VirtualizationMode="Standard">
              <ListBox.ItemTemplate>
                <DataTemplate>
                  <DockPanel>
                    <Image Width="80" Height="45" Stretch="UniformToFill" Margin="0,0,10,0" VerticalAlignment="Center" AutomationProperties.IsOffscreenBehavior="Offscreen"/>
                    <StackPanel VerticalAlignment="Center">
                      <TextBlock Text="{Binding Name}" TextWrapping="NoWrap" TextTrimming="CharacterEllipsis" AutomationProperties.IsOffscreenBehavior="Offscreen"/>
                      <TextBlock Style="{StaticResource Note}" FontSize="12" Text="{Binding Subfolder}" Visibility="{Binding SubVisibility}" AutomationProperties.IsOffscreenBehavior="Offscreen"/>
                    </StackPanel>
                  </DockPanel>
                </DataTemplate>
              </ListBox.ItemTemplate>
            </ListBox>
            <Border x:Name="PreviewBox" Grid.Column="2" Background="#1F1F1F" CornerRadius="6" ClipToBounds="True">
              <Grid>
                <MediaElement x:Name="Player" LoadedBehavior="Manual" UnloadedBehavior="Close" IsMuted="True" Stretch="Uniform" FlowDirection="LeftToRight" AutomationProperties.Name="@@previewName@@"/>
                <Image x:Name="Picture" Stretch="Uniform" FlowDirection="LeftToRight" AutomationProperties.IsOffscreenBehavior="Offscreen"/>
                <TextBlock x:Name="PreviewNote" Foreground="#E0E0E0" TextWrapping="Wrap" TextAlignment="Center" VerticalAlignment="Center" Margin="24"/>
              </Grid>
            </Border>
          </Grid>
          <Border x:Name="EmptyPanel" Grid.Row="2" Visibility="Collapsed" Background="#F5F6F9" CornerRadius="6" Padding="32">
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
          <TextBlock x:Name="WallStatus" Grid.Row="4" Style="{StaticResource Note}" AutomationProperties.LiveSetting="Polite"/>
        </Grid>

        <!-- Settings -->
        <ScrollViewer x:Name="PageSettings" Grid.Row="1" Visibility="Collapsed" VerticalScrollBarVisibility="Auto" HorizontalScrollBarVisibility="Disabled">
          <StackPanel Margin="0,0,16,0">
            <TextBlock Style="{StaticResource Heading}" Text="@@navSettings@@"/>
            <Border Style="{StaticResource Card}"><StackPanel>
            <TextBlock Style="{StaticResource SubHeading}" Text="@@modeGroupTitle@@" Margin="0,0,0,8"/>
            <GroupBox Style="{StaticResource PlainGroup}" AutomationProperties.Name="@@modeGroupTitle@@"><StackPanel x:Name="ModeList">
              <StackPanel x:Name="DailyTimeRow" Orientation="Horizontal" Margin="26,2,0,4">
                <TextBlock Text="@@modeDailyAt@@" VerticalAlignment="Center" Margin="0,0,8,0"/>
                <ComboBox x:Name="DailyHour" MinWidth="56" AutomationProperties.Name="@@timeHourName@@"/>
                <TextBlock Text=":" VerticalAlignment="Center" Margin="4,0"/>
                <ComboBox x:Name="DailyMinute" MinWidth="56" AutomationProperties.Name="@@timeMinuteName@@"/>
              </StackPanel>
              <StackPanel x:Name="HoursRow" Orientation="Horizontal" Margin="26,2,0,4">
                <ComboBox x:Name="Hours" MinWidth="70" AutomationProperties.Name="@@modeHoursUnit@@"/>
                <TextBlock Text="@@modeHoursUnit@@" VerticalAlignment="Center" Margin="8,0,0,0"/>
              </StackPanel>
            </StackPanel></GroupBox>
            </StackPanel></Border>
            <Grid>
            <Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="*"/><ColumnDefinition Width="*"/></Grid.ColumnDefinitions>
            <Border Style="{StaticResource Card}" Grid.Column="0" Margin="0,0,6,12"><StackPanel>
            <TextBlock Style="{StaticResource SubHeading}" Text="@@orderGroupTitle@@" Margin="0,0,0,8"/>
            <GroupBox Style="{StaticResource PlainGroup}" AutomationProperties.Name="@@orderGroupTitle@@">
            <StackPanel>
            <RadioButton x:Name="OrderShuffle" AutomationProperties.Name="@@orderShuffle@@" AutomationProperties.HelpText="@@orderShuffleHint@@"><StackPanel><TextBlock Text="@@orderShuffle@@" TextWrapping="Wrap"/><TextBlock Style="{StaticResource Note}" Text="@@orderShuffleHint@@"/></StackPanel></RadioButton>
            <RadioButton x:Name="OrderSequential" AutomationProperties.Name="@@orderSequential@@" AutomationProperties.HelpText="@@orderSequentialHint@@"><StackPanel><TextBlock Text="@@orderSequential@@" TextWrapping="Wrap"/><TextBlock Style="{StaticResource Note}" Text="@@orderSequentialHint@@"/></StackPanel></RadioButton>
            </StackPanel></GroupBox>
            </StackPanel></Border>
            <Border Style="{StaticResource Card}" Grid.Column="1" Margin="6,0,6,12"><StackPanel>
            <TextBlock Style="{StaticResource SubHeading}" Text="@@themeGroupTitle@@" Margin="0,0,0,8"/>
            <GroupBox Style="{StaticResource PlainGroup}" AutomationProperties.Name="@@themeGroupTitle@@"><StackPanel>
            <RadioButton x:Name="ThemeDark"><TextBlock Text="@@themeDark@@" TextWrapping="Wrap"/></RadioButton>
            <RadioButton x:Name="ThemeLight"><TextBlock Text="@@themeLight@@" TextWrapping="Wrap"/></RadioButton>
            </StackPanel></GroupBox>
            </StackPanel></Border>
            <Border Style="{StaticResource Card}" Grid.Column="2" Margin="6,0,0,12"><StackPanel>
            <TextBlock Style="{StaticResource SubHeading}" Text="@@languageGroupTitle@@" Margin="0,0,0,8"/>
            <ComboBox x:Name="Language" AutomationProperties.Name="@@languageGroupTitle@@"/>
            </StackPanel></Border>
            </Grid>
            <Border x:Name="ScreensSection" Style="{StaticResource Card}" Visibility="Collapsed"><StackPanel>
              <TextBlock Style="{StaticResource SubHeading}" Text="@@screensGroupTitle@@" Margin="0,0,0,8"/>
              <GroupBox Style="{StaticResource PlainGroup}" AutomationProperties.Name="@@screensGroupTitle@@"><StackPanel>
              <RadioButton x:Name="ScreensSame"><TextBlock Text="@@screensSame@@" TextWrapping="Wrap"/></RadioButton>
              <RadioButton x:Name="ScreensDifferent"><TextBlock Text="@@screensDifferent@@" TextWrapping="Wrap"/></RadioButton>
              </StackPanel></GroupBox>
            </StackPanel></Border>
            <Border Style="{StaticResource Card}"><StackPanel>
              <CheckBox x:Name="UseLibrary" AutomationProperties.Name="@@libraryOption@@" AutomationProperties.HelpText="@@libraryHint@@">
                <StackPanel><TextBlock Text="@@libraryOption@@" TextWrapping="Wrap"/><TextBlock Style="{StaticResource Note}" Text="@@libraryHint@@"/></StackPanel>
              </CheckBox>
            </StackPanel></Border>
            <DockPanel Margin="0,8,0,0">
              <Button x:Name="Save" Style="{StaticResource Primary}" Content="@@saveButton@@" Padding="28,7"/>
              <TextBlock x:Name="SavedText" Style="{StaticResource Note}" VerticalAlignment="Center" Margin="8,0,0,8" AutomationProperties.LiveSetting="Polite"/>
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
          <TabControl Grid.Row="1" BorderThickness="0,1,0,0" BorderBrush="#E3E6EB" Padding="0,16,0,0" Background="#FFFFFF"
                      ItemContainerStyle="{StaticResource FindMoreTabItem}">
            <TabItem Header="@@findMoreSites@@">
              <ScrollViewer Foreground="#1A1A1A" VerticalScrollBarVisibility="Auto" HorizontalScrollBarVisibility="Disabled">
                <StackPanel x:Name="SitesPanel" MaxWidth="820" Margin="0,0,12,0"/>
              </ScrollViewer>
            </TabItem>
            <TabItem Header="@@findMoreRecs@@">
              <ScrollViewer Foreground="#1A1A1A" VerticalScrollBarVisibility="Auto" HorizontalScrollBarVisibility="Disabled">
                <StackPanel x:Name="RecsPanel" MaxWidth="820" Margin="0,0,12,0"/>
              </ScrollViewer>
            </TabItem>
          </TabControl>
        </Grid>

        <!-- About -->
        <ScrollViewer x:Name="PageAbout" Grid.Row="1" Visibility="Collapsed" VerticalScrollBarVisibility="Auto" HorizontalScrollBarVisibility="Disabled">
          <StackPanel MaxWidth="760" HorizontalAlignment="Left" Margin="0,0,12,0">
            <StackPanel Orientation="Horizontal" Margin="0,0,0,16">
              <Image x:Name="AboutLogo" Width="80" Height="80" FlowDirection="LeftToRight" AutomationProperties.IsOffscreenBehavior="Offscreen"/>
              <StackPanel VerticalAlignment="Center" Margin="18,0,0,0">
                <TextBlock Text="@@appName@@" FontSize="26" FontWeight="SemiBold"/>
                <TextBlock x:Name="AboutVersion" Style="{StaticResource Note}"/>
              </StackPanel>
            </StackPanel>
            <TextBlock x:Name="AboutMadeBy" TextWrapping="Wrap"/>
            <TextBlock Margin="0,4,0,0"><Hyperlink x:Name="GithubLink"/></TextBlock>
            <Button x:Name="OpenLog" Content="@@openLogLink@@" HorizontalAlignment="Left" Margin="0,16,0,4"/>
            <TextBlock x:Name="AboutStatus" Style="{StaticResource Note}" AutomationProperties.LiveSetting="Polite"/>
            <TextBlock Style="{StaticResource SubHeading}" Text="@@aboutCredits@@"/>
            <TextBlock Text="@@aboutCreditLively@@" TextWrapping="Wrap"/>
            <TextBlock Margin="0,2,0,8"><Hyperlink x:Name="LivelyLink"/></TextBlock>
            <TextBlock x:Name="AboutCreditRecs" TextWrapping="Wrap"/>
            <StackPanel x:Name="StarterCredits" Visibility="Collapsed">
              <TextBlock Text="@@aboutCreditStarter@@" FontWeight="SemiBold" Margin="0,16,0,6"/>
              <TextBox x:Name="StarterCreditsBox" IsReadOnly="True" TextWrapping="Wrap" MaxHeight="180"
                       VerticalScrollBarVisibility="Auto" FlowDirection="LeftToRight" Padding="6" AutomationProperties.Name="@@aboutCreditStarter@@"/>
            </StackPanel>
            <Expander Header="@@aboutLicense@@" FontSize="17" FontWeight="SemiBold" Margin="0,24,0,0">
            <TextBox x:Name="LicenseBox" FontWeight="Normal" Margin="0,8,0,0" IsReadOnly="True" Height="280" FontFamily="Consolas" FontSize="12" Padding="6"
                     VerticalScrollBarVisibility="Auto" HorizontalScrollBarVisibility="Auto" FlowDirection="LeftToRight" AutomationProperties.Name="@@aboutLicense@@"/>
            </Expander>
          </StackPanel>
        </ScrollViewer>
      </Grid>
    </Grid>

    <!-- First-run welcome -->
    <ScrollViewer x:Name="WelcomeView" Visibility="Collapsed" VerticalScrollBarVisibility="Auto" HorizontalScrollBarVisibility="Disabled">
      <StackPanel MaxWidth="620" Margin="40,40,40,32" HorizontalAlignment="Center">
        <Image x:Name="WelcomeLogo" Width="72" Height="72" HorizontalAlignment="Left" Margin="0,0,0,16" FlowDirection="LeftToRight" AutomationProperties.IsOffscreenBehavior="Offscreen"/>
        <TextBlock Style="{StaticResource Heading}" Text="@@welcomeTitle@@" Margin="0,0,0,6"/>
        <TextBlock Style="{StaticResource Note}" Text="@@welcomeIntro@@"/>
        <Border x:Name="WelcomeLively" Style="{StaticResource Banner}" Visibility="Collapsed" Margin="0,24,0,0">
          <DockPanel LastChildFill="True">
            <Button x:Name="WelcomeGetLively" DockPanel.Dock="Right" Content="@@livelyMissingButton@@" Margin="12,0,0,0"/>
            <TextBlock Text="@@livelyMissingBanner@@" TextWrapping="Wrap" VerticalAlignment="Center"/>
          </DockPanel>
        </Border>
        <TextBlock Style="{StaticResource SubHeading}" Text="@@themeGroupTitle@@"/>
        <GroupBox Style="{StaticResource PlainGroup}" AutomationProperties.Name="@@themeGroupTitle@@"><StackPanel Orientation="Horizontal">
          <RadioButton x:Name="WelcomeThemeDark" Margin="0,5,24,5"><TextBlock Text="@@themeDark@@"/></RadioButton>
          <RadioButton x:Name="WelcomeThemeLight" Margin="0,5"><TextBlock Text="@@themeLight@@"/></RadioButton>
        </StackPanel></GroupBox>
        <TextBlock Style="{StaticResource SubHeading}" Text="@@modeGroupTitle@@"/>
        <GroupBox Style="{StaticResource PlainGroup}" AutomationProperties.Name="@@modeGroupTitle@@"><StackPanel x:Name="WelcomeModes"/></GroupBox>
        <StackPanel x:Name="WelcomeStarterBox" Margin="0,24,0,0">
          <CheckBox x:Name="WelcomeStarter" IsChecked="False">
            <TextBlock x:Name="WelcomeStarterText" TextWrapping="Wrap" FontWeight="SemiBold"/>
          </CheckBox>
          <TextBlock Style="{StaticResource Note}" Text="@@welcomeStarterNote@@" Margin="22,2,0,0"/>
        </StackPanel>
        <DockPanel Margin="0,32,0,0">
          <Button x:Name="WelcomeStart" Style="{StaticResource Primary}" Content="@@welcomeStart@@" Padding="36,9"/>
          <TextBlock x:Name="WelcomeStatus" Style="{StaticResource Note}" VerticalAlignment="Center" Margin="8,0,0,8" AutomationProperties.LiveSetting="Polite"/>
        </DockPanel>
      </StackPanel>
    </ScrollViewer>
  </Grid>
</Window>
'@
$xamlSource = $xaml

# Everything from here to the end of the script runs once per window. Theme and language are applied while the window is
# built, so changing either sets $script:WsRestart and closes the window; the loop then builds a new one in this same
# process (no new PowerShell start) at the same place, size and page. The body is not indented on purpose.
$script:WsGeometry = $null
do {
$script:WsRestart = $false
$script:WsConfig = Get-Config
$lang = $script:WsConfig.language
if ($lang -eq 'auto') { $lang = (Get-UICulture).Name }
$xaml = $xamlSource

# Dark is the default; config.theme = light keeps the colours above. Applied when the window is built, so changing it rebuilds the window. Dark = the light hex colours above mapped to these.
# ponytail: ComboBox and tab headers stay light in dark mode, because their default templates hard-code light colours.
$script:WsHighContrast = [Windows.SystemParameters]::HighContrast
$script:WsDark = (-not $script:WsHighContrast) -and ($script:WsConfig.theme -ne 'light')
$script:WsRuleColor = '#EEEEEE'
if ($script:WsHighContrast) {
    $hcMap = @{
        '#FFFFFF' = '{DynamicResource {x:Static SystemColors.WindowBrushKey}}'
        '#FBFCFD' = '{DynamicResource {x:Static SystemColors.ControlBrushKey}}'
        '#F1F3F6' = '{DynamicResource {x:Static SystemColors.ControlBrushKey}}'
        '#F9FAFC' = '{DynamicResource {x:Static SystemColors.ControlBrushKey}}'
        '#F5F6F9' = '{DynamicResource {x:Static SystemColors.ControlBrushKey}}'
        '#FFF4CE' = '{DynamicResource {x:Static SystemColors.ControlBrushKey}}'
        '#E6E9EE' = '{DynamicResource {x:Static SystemColors.HighlightBrushKey}}'
        '#EEF0F4' = '{DynamicResource {x:Static SystemColors.HighlightBrushKey}}'
        '#FFE8D4' = '{DynamicResource {x:Static SystemColors.HighlightBrushKey}}'
        '#E3E6EB' = '{DynamicResource {x:Static SystemColors.ControlDarkBrushKey}}'
        '#CDD1D8' = '{DynamicResource {x:Static SystemColors.ControlDarkBrushKey}}'
        '#F0D58C' = '{DynamicResource {x:Static SystemColors.ControlDarkBrushKey}}'
        '#1A1A1A' = '{DynamicResource {x:Static SystemColors.WindowTextBrushKey}}'
        '#0B5CAD' = '{DynamicResource {x:Static SystemColors.HotTrackBrushKey}}'
        'Color="#5F5F5F"' = 'Color="{DynamicResource {x:Static SystemColors.GrayTextColorKey}}"'
        'Color="#E85D04"' = 'Color="{DynamicResource {x:Static SystemColors.HighlightColorKey}}"'
    }
    foreach ($k in $hcMap.Keys) { $xaml = $xaml.Replace($k, $hcMap[$k]) }
    $xaml = $xaml.Replace('UseLayoutRounding="True">', 'UseLayoutRounding="True" Foreground="{DynamicResource {x:Static SystemColors.WindowTextBrushKey}}">')
    $xaml = $xaml.Replace('<!--THEME-->', '<Style TargetType="ComboBoxItem"><Setter Property="Foreground" Value="{DynamicResource {x:Static SystemColors.WindowTextBrushKey}}"/></Style>')
} elseif ($script:WsDark) {
    $map = @{
        '#FFFFFF' = '#202228'; '#FBFCFD' = '#2A2D34'; '#F1F3F6' = '#1A1C21'; '#E3E6EB' = '#3A3E47'
        '#F9FAFC' = '#2D3037'; '#1A1A1A' = '#F0F0F0'; '#CDD1D8' = '#50555F'; '#E6E9EE' = '#2C2F36'
        '#EEF0F4' = '#2C2F36'; '#FFE8D4' = '#4A2E21'; '#FBE6D4' = '#4A2E21'; '#F5F6F9' = '#2A2D34'; '#FFF4CE' = '#3D3515'
        '#F0D58C' = '#6B5B1E'; '#5F5F5F' = '#A8A8A8'; '#0B5CAD' = '#6CB6FF'
    }
    # Fixed light-control colours are kept for ComboBox and TabItem (see the ponytail note above).
    $xaml = $xaml.Replace('<Style TargetType="ComboBox"><Setter Property="Foreground" Value="#1A1A1A"/>', '<Style TargetType="ComboBox"><Setter Property="Foreground" Value="@@KEEP1@@"/>').Replace('<Style TargetType="TabItem"><Setter Property="Foreground" Value="#1A1A1A"/>', '<Style TargetType="TabItem"><Setter Property="Foreground" Value="@@KEEP1@@"/>')
    foreach ($k in $map.Keys) { $xaml = $xaml.Replace($k, $map[$k]) }
    $xaml = $xaml.Replace('@@KEEP1@@', '#1A1A1A')
    $xaml = $xaml.Replace('UseLayoutRounding="True">', 'UseLayoutRounding="True" Foreground="#F0F0F0">')
    $xaml = $xaml.Replace('<!--THEME-->', '<SolidColorBrush x:Key="{x:Static SystemColors.WindowBrushKey}" Color="#202228"/>
    <SolidColorBrush x:Key="{x:Static SystemColors.WindowTextBrushKey}" Color="#F0F0F0"/>
    <SolidColorBrush x:Key="{x:Static SystemColors.ControlTextBrushKey}" Color="#F0F0F0"/>
    <Style TargetType="ComboBoxItem"><Setter Property="Foreground" Value="#F0F0F0"/></Style>')
    $script:WsRuleColor = '#33363D'
}

$xaml = [regex]::Replace($xaml, '@@(\w+)@@', {
    param($m)
    $text = [Security.SecurityElement]::Escape((Get-Text $m.Groups[1].Value))
    if ($text.StartsWith('{')) { $text = '{}' + $text }
    $text
})
$window = [Windows.Markup.XamlReader]::Parse($xaml)
if ($script:WsGeometry) {
    $g = $script:WsGeometry
    $window.WindowStartupLocation = 'Manual'
    $window.Left = $g.Left; $window.Top = $g.Top; $window.Width = $g.Width; $window.Height = $g.Height
    if ($g.State -eq 'Maximized') { $window.WindowState = 'Maximized' }
} else {
    $wa = [Windows.SystemParameters]::WorkArea
    $window.Width = [Math]::Min(1060, [Math]::Max(640, $wa.Width - 24))
    $window.Height = [Math]::Min(720, [Math]::Max(440, $wa.Height - 24))
}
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
    if ($e.Uri.IsAbsoluteUri) { Open-WsWebPage $e.Uri.AbsoluteUri }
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

# Native title bar colours via src\WsCaption.dll (built at release time; no Add-Type at runtime).
function Set-WsWindowCaptionTheme([IntPtr]$Handle, [bool]$Dark) {
    $dll = Join-Path $PSScriptRoot 'WsCaption.dll'
    if (-not (Test-WsLocalPath $dll)) { return }
    try {
        $m = [Reflection.Assembly]::LoadFrom($dll).GetType('Windowseat.WsCaption').GetMethod('Apply')
        [void]$m.Invoke($null, @($Handle, $Dark))
    } catch {
        Write-Log "App: caption theme: $($_.Exception.Message)"
    }
}

# Own taskbar button with the WindowSeat icon (not PowerShell's); a pinned button relaunches the app like the Start shortcut.
function Set-WsTaskbarId([IntPtr]$Handle, [switch]$Clear) {
    $dll = Join-Path $PSScriptRoot 'WsCaption.dll'
    if (-not (Test-WsLocalPath $dll)) { return }
    try {
        $type = [Reflection.Assembly]::LoadFrom($dll).GetType('Windowseat.WsCaption')
        if ($Clear) { [void]$type.GetMethod('ClearAppId').Invoke($null, @($Handle)); return }
        $command = "`"$(Join-Path $WsSystemDir 'conhost.exe')`" --headless `"$WsPowerShell`" -NoProfile -ExecutionPolicy Bypass -File `"$WsInstallDir\App.ps1`""
        [void]$type.GetMethod('SetAppId').Invoke($null, @($Handle, 'SaadAgaria.WindowSeat', $command, (Get-Text 'appName'), "$WsInstallDir\windowseat.ico,0"))
    } catch {
        Write-Log "App: taskbar id: $($_.Exception.Message)"
    }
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
    $arguments = @('-Destination', (Join-Path $script:WsConfig.wallpaperFolder 'Starter pack'))
    if ($ShowDone) { $arguments += '-ShowDone' }
    Start-WsPowerShell "$PSScriptRoot\Get-StarterPack.ps1" $arguments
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
        $key = "mode$([char]::ToUpperInvariant($m[0]) + $m.Substring(1))"
        $title = New-WsText (Get-Text $key)
        if ($m -in 'unlock', 'signin', 'manual') {
            $stack = New-Object Windows.Controls.StackPanel
            [void]$stack.Children.Add($title)
            [void]$stack.Children.Add((New-WsText (Get-Text "${key}Hint") 'Note'))
            $radio.Content = $stack
            [Windows.Automation.AutomationProperties]::SetHelpText($radio, (Get-Text "${key}Hint"))
        } else {
            $radio.Content = $title
        }
        [Windows.Automation.AutomationProperties]::SetName($radio, (Get-Text $key))
        $radio.IsChecked = $script:WsConfig.mode -eq $m
        [void]$Panel.Children.Add($radio)
        $radios[$m] = $radio
    }
    $radios
}

function Get-WsCheckedMode($Radios) { ($Radios.GetEnumerator() | Where-Object { $_.Value.IsChecked } | Select-Object -First 1).Key }

# Keyboard focus is lost when the focused button is disabled or hidden. If focus is lost, put it on the first candidate that can take it.
function Set-WsFocus([Windows.UIElement[]]$Candidates) {
    $now = [Windows.Input.Keyboard]::FocusedElement
    if ($now -and $now.IsEnabled -and $now.IsVisible -and $now -isnot [Windows.Window]) { return }
    foreach ($c in $Candidates) { if ($c -and $c.IsEnabled -and $c.IsVisible) { [void]$c.Focus(); return } }
}
function Move-WsFocusFirst { [void]$window.MoveFocus((New-Object Windows.Input.TraversalRequest ([Windows.Input.FocusNavigationDirection]::First))) }

function Update-WsLivelyBanner {
    $vis = if (Find-LivelyInstall) { 'Collapsed' } else { 'Visible' }
    $ui.LivelyBanner.Visibility = $vis
    $ui.WelcomeLively.Visibility = $vis
}

# WPF does not tell screen readers when a TextBlock's text changes, so every status line announces itself (the XAML marks them as live regions).
$textChanged = [ComponentModel.DependencyPropertyDescriptor]::FromProperty([Windows.Controls.TextBlock]::TextProperty, [Windows.Controls.TextBlock])
foreach ($name in 'WallStatus', 'SavedText', 'AboutStatus', 'WelcomeStatus') {
    $textChanged.AddValueChanged($ui[$name], {
        param($s, $e)
        if ($s.Text) { [Windows.Automation.Peers.UIElementAutomationPeer]::CreatePeerForElement($s).RaiseAutomationEvent('LiveRegionChanged') }
    })
}

# ---------- navigation ----------

$script:WsFindMoreBuilt = $false
$pages = $ui.PageWallpapers, $ui.PageSettings, $ui.PageFindMore, $ui.PageAbout
function Show-WsPage([int]$Index) {
    for ($i = 0; $i -lt $pages.Count; $i++) { $pages[$i].Visibility = if ($i -eq $Index) { 'Visible' } else { 'Collapsed' } }
    $ui.SavedText.Text = ''
    $ui.AboutStatus.Text = ''
    if ($Index -eq 0) { Update-WsWallpaperList } else { Stop-WsPreview }
    if ($Index -eq 1) { Update-WsScreensSection }
    if ($Index -eq 2 -and -not $script:WsFindMoreBuilt) { Initialize-WsFindMore }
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
        $uri = Get-WsPreviewUri $item.Path
        if ($WsVideoExtensions -contains [IO.Path]::GetExtension($item.Path)) {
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

# Lively's library, for the "also use Lively's library" option. $script:WsLively is looked up once per process.
function Get-WsLibraryRoots {
    if (-not $script:WsConfig.useLivelyLibrary) { return @() }
    if (-not $script:WsLively) { $script:WsLively = Find-Lively }
    if ($script:WsLively) { @(Get-LivelyLibraryRoots $script:WsLively | ForEach-Object { $_.Path }) } else { @() }
}

# Folder names only: cheap enough for every window activation. The items themselves are read only when this changes.
function Get-WsLibraryNames {
    $names = foreach ($root in Get-WsLibraryRoots) {
        if ((Test-WsLocalPath $root) -and [IO.Directory]::Exists($root)) {
            Get-ChildItem -LiteralPath $root -Directory -Name -ErrorAction SilentlyContinue | ForEach-Object { "$(Split-Path $root -Leaf)\$_" }
        }
    }
    @($names) -join '|'
}

function Get-WsListKey {
    $folder = $script:WsConfig.wallpaperFolder
    $found = Get-WallpaperFiles $folder
    "$folder|$(@($found) -join '|')|$(Get-WsLibraryNames)"
}

# ---------- Thumbnails ----------
# Images decode small. A video frame is grabbed once with MediaPlayer, one video at a time, and cached as a PNG.
# ponytail: files are keyed by path+size+date, so old cache files are never pruned (a few KB each); Uninstall removes the folder.
$WsThumbDir = Join-Path $WsDataDir 'Thumbnails'
$script:WsThumbQueue = New-Object Collections.Queue
$script:WsThumbBusy = $false

function Set-WsThumbFile($image, [string]$file) {
    $bitmap = New-Object Windows.Media.Imaging.BitmapImage
    $bitmap.BeginInit()
    $bitmap.UriSource = Get-WsPreviewUri $file
    $bitmap.CacheOption = 'OnLoad'
    $bitmap.EndInit()
    $image.Source = $bitmap
}

function Add-WsThumbnail($image, [string]$path) {
    try {
        if ($WsVideoExtensions -notcontains [IO.Path]::GetExtension($path)) {
            $bitmap = New-Object Windows.Media.Imaging.BitmapImage
            $bitmap.BeginInit()
            $bitmap.UriSource = Get-WsPreviewUri $path
            $bitmap.CacheOption = 'OnLoad'
            $bitmap.DecodePixelWidth = 160
            $bitmap.EndInit()
            $image.Source = $bitmap
            return
        }
        $info = Get-Item -LiteralPath $path
        $bytes = [Text.Encoding]::UTF8.GetBytes("$path|$($info.Length)|$($info.LastWriteTimeUtc.Ticks)")
        $hash = -join ([Security.Cryptography.SHA1]::Create().ComputeHash($bytes) | ForEach-Object { $_.ToString('x2') })
        $cache = Join-Path $WsThumbDir "$hash.png"
        if (-not (Test-WsLocalPath $cache -AllowMissing)) { return }
        if ([IO.File]::Exists($cache)) { Set-WsThumbFile $image $cache; return }
        $script:WsThumbQueue.Enqueue(@($image, $path, $cache))
        Start-WsNextThumb
    } catch { Write-Log "App: no thumbnail: $($_.Exception.Message)" }
}

function Complete-WsThumb {
    if ($script:WsThumbPlayer) { $script:WsThumbPlayer.Close(); $script:WsThumbPlayer = $null }
    $script:WsThumbBusy = $false
    Start-WsNextThumb
}

function Start-WsNextThumb {
    if ($script:WsThumbBusy -or $script:WsThumbQueue.Count -eq 0) { return }
    $script:WsThumbBusy = $true
    $script:WsThumbJob = $script:WsThumbQueue.Dequeue()
    try {
        $player = New-Object Windows.Media.MediaPlayer
        $player.IsMuted = $true
        $player.ScrubbingEnabled = $true
        $script:WsThumbPlayer = $player
        $player.Add_MediaFailed({ Complete-WsThumb })
        $player.Add_MediaOpened({
            # Wait for the first frame to be decoded at the seek position, then draw it.
            $p = $script:WsThumbPlayer
            if ($p.NaturalDuration.HasTimeSpan) { $p.Position = [TimeSpan]::FromSeconds([Math]::Min(1, $p.NaturalDuration.TimeSpan.TotalSeconds / 2)) }
            $p.Play()
            $timer = New-Object Windows.Threading.DispatcherTimer
            $timer.Interval = [TimeSpan]::FromMilliseconds(600)
            $timer.Add_Tick({
                param($s, $e)
                $s.Stop()
                try {
                    $p = $script:WsThumbPlayer
                    $w = 160; $h = 90
                    $scale = [Math]::Max($w / $p.NaturalVideoWidth, $h / $p.NaturalVideoHeight)
                    $vw = $p.NaturalVideoWidth * $scale; $vh = $p.NaturalVideoHeight * $scale
                    $visual = New-Object Windows.Media.DrawingVisual
                    $dc = $visual.RenderOpen()
                    $dc.DrawVideo($p, (New-Object Windows.Rect (($w - $vw) / 2), (($h - $vh) / 2), $vw, $vh))
                    $dc.Close()
                    $target = New-Object Windows.Media.Imaging.RenderTargetBitmap $w, $h, 96, 96, ([Windows.Media.PixelFormats]::Pbgra32)
                    $target.Render($visual)
                    $encoder = New-Object Windows.Media.Imaging.PngBitmapEncoder
                    $encoder.Frames.Add([Windows.Media.Imaging.BitmapFrame]::Create($target))
                    if (-not (Test-WsLocalPath $WsThumbDir -AllowMissing)) { throw 'Unavailable thumbnail folder' }
                    [void][IO.Directory]::CreateDirectory($WsThumbDir)
                    $stream = [IO.File]::Open($script:WsThumbJob[2], 'CreateNew', 'Write', 'None')
                    try { $encoder.Save($stream) } finally { $stream.Dispose() }
                    Set-WsThumbFile $script:WsThumbJob[0] $script:WsThumbJob[2]
                } catch { Write-Log "App: no thumbnail: $($_.Exception.Message)" }
                Complete-WsThumb
            })
            $timer.Start()
        })
        $player.Open((Get-WsPreviewUri $script:WsThumbJob[1]))
    } catch {
        Write-Log "App: no thumbnail: $($_.Exception.Message)"
        Complete-WsThumb
    }
}

function Find-WsChildImage($Node) {
    if ($Node -is [Windows.Controls.Image]) { return $Node }
    $count = [Windows.Media.VisualTreeHelper]::GetChildrenCount($Node)
    for ($i = 0; $i -lt $count; $i++) {
        $found = Find-WsChildImage ([Windows.Media.VisualTreeHelper]::GetChild($Node, $i))
        if ($found) { return $found }
    }
}

function Update-WsVisibleThumbs {
    if (-not $ui.WallList.Items.Count) { return }
    $gen = $ui.WallList.ItemContainerGenerator
    for ($i = 0; $i -lt $ui.WallList.Items.Count; $i++) {
        $container = $gen.ContainerFromIndex($i)
        if (-not $container) { continue }
        $img = Find-WsChildImage $container
        $entry = $container.DataContext
        if ($img -and $null -eq $img.Source) { Add-WsThumbnail $img $(if ($entry.Thumb) { $entry.Thumb } else { $entry.Path }) }
    }
}

function Update-WsWallpaperList {
    $folder = $script:WsConfig.wallpaperFolder
    $selected = if ($ui.WallList.SelectedItem) { $ui.WallList.SelectedItem.Path }
    $found = @()
    if ((Test-WsWallpaperFolder $folder) -and [IO.Directory]::Exists($folder)) {
        $found = Get-WallpaperFiles $folder   # always an array; @() around it would wrap an empty one into one item
        $ui.FolderCount.Text = if ($found.Count -eq 1) { Get-Text 'folderCountOne' } else { Get-Text 'folderCount' $found.Count }
    } else { $ui.FolderCount.Text = Get-Text 'folderMissing' }
    $ui.FolderPath.Text = $folder
    $ui.FolderPath.ToolTip = $folder
    $script:WsListKey = "$folder|$($found -join '|')|$(Get-WsLibraryNames)"
    $libraryItems = @()
    if (@(Get-WsLibraryRoots).Count) {
        $libraryItems = @(Get-LivelyLibraryItems $script:WsLively @($found | ForEach-Object { Join-Path $folder $_ }) @((Get-State).createdImports))
    }

    if (@(Get-WsLibraryRoots).Count -and $ui.FolderCount.Text -ne (Get-Text 'folderMissing')) {
        $total = $found.Count + $libraryItems.Count
        $ui.FolderCount.Text = if ($total -eq 1) { Get-Text 'folderCountTotalOne' } else { Get-Text 'folderCountTotal' $total }
    }

    $script:WsThumbQueue.Clear()
    $selectedItem = $null
    $items = [Collections.Generic.List[object]]::new($found.Count)
    foreach ($relative in $found) {
        $fullPath = Join-Path $folder $relative
        $fileName = [IO.Path]::GetFileName($relative)
        $subfolder = Split-Path -Parent $relative
        $entry = [pscustomobject]@{
            Path = $fullPath
            Thumb = $null
            Name = $fileName
            Subfolder = $subfolder
            SubVisibility = if ($subfolder) { 'Visible' } else { 'Collapsed' }
            AccessibleName = if ($subfolder) { "$fileName, $subfolder" } else { $fileName }
        }
        $items.Add($entry)
        if ($fullPath -eq $selected) { $selectedItem = $entry }
    }
    # Lively library items follow the folder's files. Path is the media file, which "Set as wallpaper now" passes on.
    $libraryLabel = Get-Text 'libraryItemLabel'
    foreach ($item in $libraryItems) {
        $entry = [pscustomobject]@{
            Path = $item.Media
            Thumb = $item.Thumbnail
            Name = $item.Title
            Subfolder = $libraryLabel
            SubVisibility = 'Visible'
            AccessibleName = "$($item.Title), $libraryLabel"
        }
        $items.Add($entry)
        if ($item.Media -eq $selected) { $selectedItem = $entry }
    }
    $ui.WallList.ItemsSource = $items
    if ($selectedItem) { $ui.WallList.SelectedItem = $selectedItem } else { Show-WsPreview }
    [void]$window.Dispatcher.BeginInvoke([Action]{ Update-WsVisibleThumbs }, [Windows.Threading.DispatcherPriority]::Loaded)

    $empty = $items.Count -eq 0
    $ui.EmptyPanel.Visibility = if ($empty) { 'Visible' } else { 'Collapsed' }
    $ui.ListArea.Visibility = if ($empty) { 'Collapsed' } else { 'Visible' }
    $ui.Starter.Visibility = if ($script:WsReleaseMb -and -not (Test-StarterPackComplete $folder)) { 'Visible' } else { 'Collapsed' }
    Update-WsButtons
}

function Invoke-WsRotation([string]$Path) {
    $returnTo = [Windows.Input.Keyboard]::FocusedElement
    $script:WsBusy = $true
    Update-WsButtons
    $ui.WallStatus.Text = Get-Text 'changing'
    $arguments = if ($Path) { @('-File', $Path) } else { @() }
    Wait-WsProcess (Start-WsPowerShell "$PSScriptRoot\Rotate.ps1" $arguments) {
        param($code)
        $script:WsBusy = $false
        Update-WsButtons
        $ui.WallStatus.Text = if ($code -eq 0) { Get-Text 'changeDone' } else { Get-Text 'changeFailed' (Get-Text 'aboutLink') (Get-Text 'openLogLink') }
        Set-WsFocus $returnTo, $ui.ChangeNow, $ui.WallList
        if ($code -ne 0 -and $Path -and -not [IO.File]::Exists($Path)) { Update-WsWallpaperList }
    }
}

$ui.WallList.Add_SelectionChanged({ Show-WsPreview; Update-WsButtons })
$ui.WallList.Add_SizeChanged({ Update-WsVisibleThumbs })
$ui.WallList.Add_KeyDown({
    param($s, $e)
    if ($e.Key -eq 'Return' -and $ui.SetNow.IsEnabled) { Invoke-WsRotation $ui.WallList.SelectedItem.Path; $e.Handled = $true }
})
$ui.WallList.AddHandler([Windows.Controls.ScrollViewer]::ScrollChangedEvent, [Windows.Controls.ScrollChangedEventHandler]{ Update-WsVisibleThumbs })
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
    Update-WsLivelyBanner
    if ($ui.MainView.Visibility -ne 'Visible') { return }
    if ($ui.PageSettings.Visibility -eq 'Visible') { Update-WsScreensSection }
    if ($ui.PageWallpapers.Visibility -eq 'Visible' -and (Get-WsListKey) -ne $script:WsListKey) { Update-WsWallpaperList }
})

$ui.SetNow.Add_Click({ if ($ui.WallList.SelectedItem) { Invoke-WsRotation $ui.WallList.SelectedItem.Path } })
$ui.ChangeNow.Add_Click({ Invoke-WsRotation })
$ui.EmptyFindMore.Add_Click({ $ui.Nav.SelectedIndex = 2 })
$ui.OpenFolder.Add_Click({
    if (-not (Test-WsWallpaperFolder $script:WsConfig.wallpaperFolder)) { $ui.WallStatus.Text = Get-Text 'folderMissing'; return }
    try {
        [void][IO.Directory]::CreateDirectory($script:WsConfig.wallpaperFolder)
        Start-Process -FilePath $script:WsConfig.wallpaperFolder
    } catch {
        Write-Log "App: open folder failed: $($_.Exception.Message)"
        $ui.WallStatus.Text = Get-Text 'folderMissing'
    }
})
$ui.ChooseFolder.Add_Click({
    $dialog = New-Object Windows.Forms.FolderBrowserDialog
    $dialog.Description = Get-Text 'chooseFolderDescription'
    $dialog.ShowNewFolderButton = $true
    if (Test-WsLocalPath $script:WsConfig.wallpaperFolder) { $dialog.SelectedPath = $script:WsConfig.wallpaperFolder }
    # A WinForms dialog needs a WinForms owner to stay in front of this window.
    $owner = New-Object Windows.Forms.NativeWindow
    $owner.AssignHandle((New-Object Windows.Interop.WindowInteropHelper $window).Handle)
    try { $chosen = $dialog.ShowDialog($owner) -eq 'OK' } finally { $owner.ReleaseHandle() }
    if (-not $chosen) { return }
    if (-not (Test-WsWallpaperFolder $dialog.SelectedPath)) {
        $ui.WallStatus.Text = Get-Text 'chooseLocalFolder'
        return
    }
    try {
        $config = Get-Config
        $config.wallpaperFolder = $dialog.SelectedPath
        Save-Config $config
        $script:WsConfig = $config
        Set-WsShortcuts $config.wallpaperFolder
        Write-Log "App: wallpaper folder changed to $($config.wallpaperFolder)"
        Update-WsWallpaperList
    } catch {
        Write-Log "App: choose folder failed: $($_.Exception.Message)"
        $ui.WallStatus.Text = Get-Text 'saveFailed'
    }
})
if ($script:WsReleaseMb) { $ui.Starter.Content = Get-Text 'starterButton' $script:WsReleaseMb }
$ui.Starter.Add_Click({
    $ui.Starter.IsEnabled = $false
    Wait-WsProcess (Start-WsStarterPack -ShowDone) { $ui.Starter.IsEnabled = $true; Update-WsWallpaperList; Set-WsFocus $ui.Starter, $ui.ChangeNow, $ui.OpenFolder }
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
function Update-WsScreensSection {
    $multi = [Windows.Forms.Screen]::AllScreens.Length -gt 1
    $ui.ScreensSection.Visibility = if ($multi) { 'Visible' } else { 'Collapsed' }
    if ($multi) {
        $ui.ScreensSame.IsChecked = $script:WsConfig.screens -eq 'same'
        $ui.ScreensDifferent.IsChecked = $script:WsConfig.screens -eq 'different'
    }
}
Update-WsScreensSection
$ui.UseLibrary.IsChecked = [bool]$script:WsConfig.useLivelyLibrary

$ui.ThemeDark.IsChecked = $script:WsConfig.theme -ne 'light'
$ui.ThemeLight.IsChecked = $script:WsConfig.theme -eq 'light'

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
    try {
        $config = Get-Config
        $config.mode = Get-WsCheckedMode $script:ModeRadios
        $config.intervalHours = [int]$ui.Hours.SelectedItem
        $config.dailyTime = '{0:D2}:{1:D2}' -f [int]$ui.DailyHour.SelectedItem, [int]$ui.DailyMinute.SelectedItem
        $config.order = if ($ui.OrderSequential.IsChecked) { 'sequential' } else { 'shuffle' }
        if ($ui.ScreensSection.Visibility -eq 'Visible') { $config.screens = if ($ui.ScreensDifferent.IsChecked) { 'different' } else { 'same' } }
        $config.useLivelyLibrary = [bool]$ui.UseLibrary.IsChecked
        $config.paused = $false
        $newTheme = if ($ui.ThemeLight.IsChecked) { 'light' } else { 'dark' }
        $languageChanged = $config.language -ne $ui.Language.SelectedItem.Tag -or $config.theme -ne $newTheme
        $config.theme = $newTheme
        $config.language = $ui.Language.SelectedItem.Tag
        Save-Config $config
        $script:WsConfig = $config
        Set-WindowseatSchedule -Mode $config.mode -IntervalHours $config.intervalHours -DailyTime $config.dailyTime
        Write-Log "App: settings saved: mode=$($config.mode) intervalHours=$($config.intervalHours) dailyTime=$($config.dailyTime) order=$($config.order) screens=$($config.screens) useLivelyLibrary=$($config.useLivelyLibrary) language=$($config.language)"
        if ($languageChanged) {
            # Every text was filled in once at startup, so reopen in the new language; the shortcut names follow it too.
            $script:WsTexts = $null
            Set-WsShortcuts $config.wallpaperFolder
            $script:WsRestart = $true
            $window.Close()
            return
        }
        $ui.SavedText.Text = Get-Text 'settingsSaved'
    } catch {
        Write-Log "App: settings save failed: $($_.Exception.Message)"
        $ui.SavedText.Text = Get-Text 'saveFailed'
    }
})

# ---------- Find more wallpapers page ----------

function Add-WsOnlineButton($Panel, [string]$DocName) {
    $button = New-Object Windows.Controls.Button
    $button.Content = Get-Text 'findMoreOnline'
    $button.HorizontalAlignment = 'Left'
    $button.Tag = "$WsGithubPage/blob/main/docs/$DocName"
    $button.Add_Click({ param($s) Open-WsWebPage $s.Tag })
    [void]$Panel.Children.Add($button)
}

function Initialize-WsFindMore {
    $script:WsFindMoreBuilt = $true
    $markdown = Read-WsPage (Find-WsFile 'wallpaper-sites.md' 'docs\wallpaper-sites.md')
    if ($markdown) {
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
            $card.BorderBrush = if ($script:WsHighContrast) { [Windows.SystemColors]::ControlDarkBrush } elseif ($script:WsDark) { '#3A3E47' } else { '#E3E6EB' }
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

    $recsDoc = Read-WsPage (Find-WsFile 'my-recommendations.md' 'docs\my-recommendations.md')
    if ($recsDoc) {
        $intro = New-WsText (Get-Text 'findMoreRecsIntro')
        $intro.Margin = '0,0,0,16'
        [void]$ui.RecsPanel.Children.Add($intro)
        $chipColor = if ($script:WsDark) { '#3A3E47' } else { '#E6E9EE' }
        function Get-WsSiteColor([string]$Site) {
            if ($script:WsHighContrast) { return @{ Bg = [Windows.SystemColors]::ControlBrush; Fg = [Windows.SystemColors]::ControlTextBrush } }
            $light = @(('#DCEBFA', '#0B4F8A'), ('#DFF3E3', '#1E6B34'), ('#FFE8D4', '#8A4310'), ('#EBDDF7', '#5B2A86'), ('#FADCE3', '#8A1F3D'), ('#D9F0F0', '#14606A'))
            $dark = @(('#1F3A52', '#9CCBF5'), ('#1F3F2A', '#9BDDAE'), ('#4A2A14', '#F2B98A'), ('#38274D', '#CDB0EA'), ('#4D2230', '#F0A6BA'), ('#1B4044', '#8ED6DB'))
            $pinned = @{ 'motionbgs.com' = 0; 'pixabay.com' = 1; 'pexels.com' = 2; 'moewalls.com' = 3 }
            $index = $pinned[$Site]
            if ($null -eq $index) {
                $sum = 0
                foreach ($c in $Site.ToCharArray()) { $sum += [int]$c }
                $index = $sum % 6
            }
            $pair = if ($script:WsDark) { $dark[$index] } else { $light[$index] }
            @{ Bg = $pair[0]; Fg = $pair[1] }
        }
        $script:RecRows = @()
        $script:RecFilters = @()
        $filterBar = New-Object Windows.Controls.WrapPanel
        $filterBar.Margin = '0,0,0,12'
        [void]$ui.RecsPanel.Children.Add($filterBar)
        $listPanel = New-Object Windows.Controls.StackPanel
        [void]$ui.RecsPanel.Children.Add($listPanel)
        $cardStyle = $window.FindResource('CardButton')
        $chipStyle = $window.FindResource('ChipButton')

        foreach ($row in @(Get-WsMarkdownRows $recsDoc)) {
            $link = if ($row.Count -gt 1) { Get-WsMarkdownLink $row[1] }
            if (-not $link) { continue }
            $card = New-Object Windows.Controls.Button
            $card.Style = $cardStyle
            $card.ToolTip = $link.Url
            $card.Tag = @{ Url = $link.Url; Site = $link.Text }
            [Windows.Automation.AutomationProperties]::SetName($card, "$($row[0]), $($link.Text)")
            $card.Add_Click({ param($s) Open-WsWebPage $s.Tag.Url })
            $line = New-Object Windows.Controls.DockPanel
            $openBadge = New-Object Windows.Controls.Border
            $openBadge.BorderBrush = if ($script:WsHighContrast) { [Windows.SystemColors]::ControlDarkBrush } elseif ($script:WsDark) { '#50555F' } else { '#CDD1D8' }
            $openBadge.BorderThickness = '1'
            $openBadge.CornerRadius = '6'
            $openBadge.Padding = '12,4'
            $openBadge.Child = New-WsText ((Get-Text 'findMoreOpen') + ' ↗')
            [Windows.Controls.DockPanel]::SetDock($openBadge, 'Right')
            [void]$line.Children.Add($openBadge)
            $chip = New-Object Windows.Controls.Border
            $siteColor = Get-WsSiteColor $link.Text
            $chip.Background = $siteColor.Bg
            $chip.CornerRadius = '10'
            $chip.Padding = '8,2'
            $chip.Margin = '12,0'
            $chip.VerticalAlignment = 'Center'
            $chipText = New-WsText $link.Text
            $chipText.Foreground = $siteColor.Fg
            $chipText.FontSize = 12
            $chip.Child = $chipText
            [Windows.Controls.DockPanel]::SetDock($chip, 'Right')
            [void]$line.Children.Add($chip)
            $title = New-WsText $row[0]
            $title.VerticalAlignment = 'Center'
            [void]$line.Children.Add($title)
            $card.Content = $line
            [void]$listPanel.Children.Add($card)
            $script:RecRows += $card
        }

        function Update-WsRecFilter([string]$Site) {
            foreach ($card in $script:RecRows) {
                $card.Visibility = if (-not $Site -or $card.Tag.Site -eq $Site) { 'Visible' } else { 'Collapsed' }
            }
            foreach ($b in $script:RecFilters) {
                $on = $b.Tag.Site -eq $Site
                $b.BorderBrush = if ($on) { $b.Tag.Fg } else { 'Transparent' }
                $b.Content.FontWeight = if ($on) { 'SemiBold' } else { 'Normal' }
            }
        }

        $sites = @('') + @($script:RecRows | ForEach-Object { $_.Tag.Site } | Sort-Object -Unique)
        foreach ($site in $sites) {
            $siteColor = if ($site) { Get-WsSiteColor $site } elseif ($script:WsHighContrast) { @{ Bg = [Windows.SystemColors]::ControlBrush; Fg = [Windows.SystemColors]::ControlTextBrush } } else { @{ Bg = $chipColor; Fg = if ($script:WsDark) { '#F0F0F0' } else { '#1A1A1A' } } }
            $b = New-Object Windows.Controls.Button
            $b.Style = $chipStyle
            $b.Background = $siteColor.Bg
            $labelText = if ($site) { $site } else { Get-Text 'findMoreAll' }
            $label = New-WsText $labelText
            $label.Foreground = $siteColor.Fg
            $b.Content = $label
            $b.Tag = @{ Site = $site; Fg = $siteColor.Fg }
            [Windows.Automation.AutomationProperties]::SetName($b, $labelText)
            $b.Add_Click({ param($s) Update-WsRecFilter $s.Tag.Site })
            [void]$filterBar.Children.Add($b)
            $script:RecFilters += $b
        }
        Update-WsRecFilter ''
    } else { Add-WsOnlineButton $ui.RecsPanel 'my-recommendations.md' }
}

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
    $found = Read-WsPage $credits
    $ui.StarterCredits.Visibility = if ($found) { 'Visible' } else { 'Collapsed' }
    if ($found) { $ui.StarterCreditsBox.Text = $found.Trim() }
}

$ui.OpenLog.Add_Click({
    if (Test-WsLocalPath $WsLogPath) { Start-Process "$WsSystemDir\notepad.exe" -ArgumentList "`"$WsLogPath`"" }
    else { $ui.AboutStatus.Text = Get-Text 'noLogYet' }
})
$ui.BannerGetLively.Add_Click({ Open-WsWebPage $WsLivelyDownloadPage })

# ---------- first-run welcome ----------

$script:WelcomeRadios = New-WsModeRadios $ui.WelcomeModes
$ui.WelcomeThemeDark.IsChecked = $script:WsDark
$ui.WelcomeThemeLight.IsChecked = -not $script:WsDark
# The theme is applied once at start, so a different choice reopens the welcome in that theme.
$changeTheme = {
    $newTheme = if ($ui.WelcomeThemeLight.IsChecked) { 'light' } else { 'dark' }
    $config = Get-Config
    if ($config.theme -eq $newTheme) { return }
    $config.theme = $newTheme
    try {
        Save-Config $config
        Write-Log "App: welcome: theme=$newTheme"
        $script:WsRestart = $true
        $window.Close()
    } catch {
        Write-Log "App: welcome theme save failed: $($_.Exception.Message)"
        $ui.WelcomeStatus.Text = Get-Text 'saveFailed'
    }
}
$ui.WelcomeThemeDark.Add_Click($changeTheme)
$ui.WelcomeThemeLight.Add_Click($changeTheme)
if ($script:WsReleaseMb -and -not (Test-StarterPackComplete $script:WsConfig.wallpaperFolder)) {
    $ui.WelcomeStarterText.Text = Get-Text 'welcomeStarter' $script:WsReleaseMb
} else {
    $ui.WelcomeStarterBox.Visibility = 'Collapsed'
    $ui.WelcomeStarter.IsChecked = $false
}
Update-WsLivelyBanner
$ui.WelcomeGetLively.Add_Click({ Open-WsWebPage $WsLivelyDownloadPage })

# welcomeDone is saved before the rotation starts, because Rotate.ps1 rewrites state.json when it finishes.
function Complete-WsWelcome {
    try {
        $state = Get-State
        $state.welcomeDone = $true
        Save-State $state
    } catch {
        Write-Log "App: welcome state save failed: $($_.Exception.Message)"
        $ui.WelcomeStatus.Text = Get-Text 'saveFailed'
        $ui.WelcomeStart.IsEnabled = $true
        return
    }
    Write-Log 'App: welcome finished'
    $ui.WelcomeView.Visibility = 'Collapsed'
    $ui.MainView.Visibility = 'Visible'
    Update-WsLivelyBanner
    $ui.Nav.SelectedIndex = 0
    [void]$window.Dispatcher.BeginInvoke([Action]{ Move-WsFocusFirst }, [Windows.Threading.DispatcherPriority]::Loaded)
    if ($ui.WallList.Items.Count -gt 0) { Invoke-WsRotation }
}

$ui.WelcomeStart.Add_Click({
    $ui.WelcomeStart.IsEnabled = $false
    $ui.WelcomeStatus.Text = Get-Text 'welcomeWorking'
    try {
        $config = Get-Config
        $config.mode = Get-WsCheckedMode $script:WelcomeRadios
        $config.paused = $false
        Save-Config $config
        $script:WsConfig = $config
        foreach ($m in $script:ModeRadios.Keys) { $script:ModeRadios[$m].IsChecked = $m -eq $config.mode }
        Set-WindowseatSchedule -Mode $config.mode -IntervalHours $config.intervalHours -DailyTime $config.dailyTime
        Write-Log "App: welcome: mode=$($config.mode) dailyTime=$($config.dailyTime) starterPack=$($ui.WelcomeStarter.IsChecked)"
        if ($ui.WelcomeStarter.IsChecked) { Wait-WsProcess (Start-WsStarterPack) { Complete-WsWelcome } } else { Complete-WsWelcome }
    } catch {
        Write-Log "App: welcome start failed: $($_.Exception.Message)"
        $ui.WelcomeStatus.Text = Get-Text 'saveFailed'
        $ui.WelcomeStart.IsEnabled = $true
    }
})

# ---------- run ----------

# A deleted config.json means starting over, so the welcome comes back too.
if ((Get-State).welcomeDone -eq $true -and (Test-Path -LiteralPath $WsConfigPath)) {
    $ui.MainView.Visibility = 'Visible'
    Update-WsLivelyBanner
    $ui.Nav.SelectedIndex = if ($script:WsGeometry) { $script:WsGeometry.Page } else { 0 }
} else {
    $ui.WelcomeView.Visibility = 'Visible'
    # ponytail: first-run only; later launches stay 1060x720 until we save bounds in state.json
    $window.WindowState = 'Maximized'
}

# Keyboard and screen-reader users start on the first control, not on nothing.
$window.Add_ContentRendered({ Move-WsFocusFirst })
$window.Add_SourceInitialized({
    $script:WsHwnd = (New-Object Windows.Interop.WindowInteropHelper $window).Handle
    Set-WsTaskbarId -Handle $script:WsHwnd
    if (-not $script:WsHighContrast) {
        Set-WsWindowCaptionTheme -Handle $script:WsHwnd -Dark $script:WsDark
    }
})

$window.Add_Closed({
    Set-WsTaskbarId -Handle $script:WsHwnd -Clear
    Stop-WsPreview
    $b = $window.RestoreBounds
    $script:WsGeometry = @{ Left = $b.Left; Top = $b.Top; Width = $b.Width; Height = $b.Height; State = [string]$window.WindowState; Page = [Math]::Max(0, $ui.Nav.SelectedIndex) }
})
[void]$window.ShowDialog()
} while ($script:WsRestart)
$mutex.ReleaseMutex()
$mutex.Dispose()
