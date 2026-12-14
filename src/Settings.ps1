# The settings window: one screen, no tabs, large controls, plain wording, for non-technical users
# anywhere in the world. Launched via conhost --headless (see Install.ps1's Set-WsShortcuts), so there
# is no console window; every error must show up in a message box or the log, never on a console.

. "$PSScriptRoot\Common.ps1"
. "$PSScriptRoot\Schedule.ps1"
. "$PSScriptRoot\Rotate.ps1"   # only for Get-WallpaperFiles; its own -Auto switch is unused here.
. "$PSScriptRoot\Install.ps1" # only for Set-WsShortcuts; its own Mode/Silent/StarterPack switches are unused here.

if ($MyInvocation.InvocationName -eq '.') { return }

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

$WsGithubPage = 'https://github.com/c-o-d-e-r-s-a/windowseat'
$WsLivelyPage = 'https://www.rocksdanister.com/lively/'
$WsRtlLocales = 'ar', 'he', 'fa', 'ur'

# ---------- small layout helpers ----------
# Everything in this window is auto-sized from its own content (never a fixed pixel position), so long
# translations and 150%+ DPI scaling never get clipped. The whole form has exactly one child, a top-down
# FlowLayoutPanel; a Form.AutoSize with several competing Dock=Top/Bottom/Fill children under-measures its
# own height (verified while building this), but one Dock=Fill child of an AutoSize container, the same
# trick used inside every GroupBox below, sizes correctly.

function New-WsSection([string]$Title) {
    $box = New-Object System.Windows.Forms.GroupBox
    $box.Text = $Title
    $box.AutoSize = $true
    $box.AutoSizeMode = 'GrowAndShrink'
    $box.Padding = New-Object System.Windows.Forms.Padding(12, 6, 12, 10)
    $box.Margin = New-Object System.Windows.Forms.Padding(0, 0, 0, 10)
    $panel = New-Object System.Windows.Forms.TableLayoutPanel
    $panel.Dock = 'Fill'
    $panel.AutoSize = $true
    $panel.AutoSizeMode = 'GrowAndShrink'
    $panel.ColumnCount = 1
    [void]$panel.ColumnStyles.Add((New-Object System.Windows.Forms.ColumnStyle([System.Windows.Forms.SizeType]::Percent, 100)))
    $box.Controls.Add($panel)
    [pscustomobject]@{ Box = $box; Panel = $panel }
}

function Add-WsRow([System.Windows.Forms.TableLayoutPanel]$Panel, [System.Windows.Forms.Control]$Control, [switch]$Fill) {
    $Panel.RowCount++
    [void]$Panel.RowStyles.Add((New-Object System.Windows.Forms.RowStyle([System.Windows.Forms.SizeType]::AutoSize)))
    $Control.Margin = New-Object System.Windows.Forms.Padding(0, 3, 0, 3)
    if ($Fill) { $Control.Dock = 'Fill' }
    [void]$Panel.Controls.Add($Control)
}

function New-WsFlow {
    $flow = New-Object System.Windows.Forms.FlowLayoutPanel
    $flow.AutoSize = $true
    $flow.AutoSizeMode = 'GrowAndShrink'
    $flow.FlowDirection = 'LeftToRight'
    $flow.WrapContents = $false
    $flow
}

# ---------- state that isn't a control's own property ----------

$script:WsConfig = Get-Config
$script:WsFolder = $script:WsConfig.wallpaperFolder

$lang = $script:WsConfig.language
if ($lang -eq 'auto') { $lang = (Get-UICulture).Name }
$isRtl = $WsRtlLocales -contains $lang.Split('-')[0]

$localeDir = "$PSScriptRoot\locales", "$PSScriptRoot\..\locales" | Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1
$languages = [System.Collections.Generic.List[object]]::new()
$languages.Add([pscustomobject]@{ Code = 'auto'; Name = (Get-Text 'languageAuto') })
if ($localeDir) {
    Get-ChildItem -LiteralPath $localeDir -Filter '*.json' | Sort-Object Name | ForEach-Object {
        $code = [IO.Path]::GetFileNameWithoutExtension($_.Name)
        $data = Read-Json $_.FullName
        $name = if ($data -and $data._language) { $data._language } else { $code }
        $languages.Add([pscustomobject]@{ Code = $code; Name = $name })
    }
}

# ---------- form ----------

$form = New-Object System.Windows.Forms.Form
$form.Text = Get-Text 'settingsTitle'
$form.Font = [System.Drawing.SystemFonts]::MessageBoxFont
$form.AutoScaleMode = [System.Windows.Forms.AutoScaleMode]::Dpi
$form.StartPosition = 'CenterScreen'
$form.AutoSize = $true
$form.AutoSizeMode = 'GrowAndShrink'
$form.FormBorderStyle = 'FixedDialog'
$form.MaximizeBox = $false
$form.MinimizeBox = $false
if ($isRtl) { $form.RightToLeft = 'Yes'; $form.RightToLeftLayout = $true }

$outer = New-Object System.Windows.Forms.FlowLayoutPanel
$outer.Dock = 'Fill'
$outer.AutoSize = $true
$outer.AutoSizeMode = 'GrowAndShrink'
$outer.FlowDirection = 'TopDown'
$outer.WrapContents = $false
$outer.Padding = New-Object System.Windows.Forms.Padding(12)
[void]$form.Controls.Add($outer)

$lively = Find-Lively
if (-not $lively) {
    $bannerFlow = New-WsFlow
    $bannerFlow.Margin = New-Object System.Windows.Forms.Padding(0, 0, 0, 10)
    $lblBanner = New-Object System.Windows.Forms.Label
    $lblBanner.AutoSize = $true
    $lblBanner.Text = Get-Text 'livelyMissingBanner'
    $lblBanner.Margin = New-Object System.Windows.Forms.Padding(0, 6, 10, 0)
    $btnGetLively = New-Object System.Windows.Forms.Button
    $btnGetLively.AutoSize = $true
    $btnGetLively.AutoSizeMode = 'GrowAndShrink'
    $btnGetLively.Text = Get-Text 'livelyMissingButton'
    $btnGetLively.Add_Click({ Start-Process $WsLivelyPage })
    [void]$bannerFlow.Controls.Add($lblBanner)
    [void]$bannerFlow.Controls.Add($btnGetLively)
    [void]$outer.Controls.Add($bannerFlow)
}

# When should your wallpaper change?
$modeSection = New-WsSection (Get-Text 'modeGroupTitle')
$modeRadios = [ordered]@{}
foreach ($m in 'unlock', 'daily', 'hours', 'signin', 'manual') {
    $radio = New-Object System.Windows.Forms.RadioButton
    $radio.AutoSize = $true
    $radio.Text = Get-Text "mode$([char]::ToUpper($m[0]) + $m.Substring(1))"
    $radio.Tag = $m
    $radio.Checked = ($script:WsConfig.mode -eq $m)
    $modeRadios[$m] = $radio
    Add-WsRow $modeSection.Panel $radio
    if ($m -eq 'hours') {
        $hoursRow = New-WsFlow
        $hoursRow.Margin = New-Object System.Windows.Forms.Padding(22, 0, 0, 0)
        $numHours = New-Object System.Windows.Forms.NumericUpDown
        $numHours.Minimum = 1
        $numHours.Maximum = 24
        $numHours.Value = [Math]::Min(24, [Math]::Max(1, [int]$script:WsConfig.intervalHours))
        $numHours.Width = [int](3 * $form.Font.Height)
        $lblHoursUnit = New-Object System.Windows.Forms.Label
        $lblHoursUnit.AutoSize = $true
        $lblHoursUnit.Text = Get-Text 'modeHoursUnit'
        $lblHoursUnit.Margin = New-Object System.Windows.Forms.Padding(6, 6, 0, 0)
        [void]$hoursRow.Controls.Add($numHours)
        [void]$hoursRow.Controls.Add($lblHoursUnit)
        Add-WsRow $modeSection.Panel $hoursRow
    }
}
$syncHoursRow = { $hoursRow.Visible = $modeRadios['hours'].Checked }
foreach ($radio in $modeRadios.Values) { $radio.Add_CheckedChanged($syncHoursRow) }
& $syncHoursRow
[void]$outer.Controls.Add($modeSection.Box)

# Order
$orderSection = New-WsSection (Get-Text 'orderGroupTitle')
$radShuffle = New-Object System.Windows.Forms.RadioButton
$radShuffle.AutoSize = $true
$radShuffle.Text = Get-Text 'orderShuffle'
$radShuffle.Checked = ($script:WsConfig.order -eq 'shuffle')
$radSequential = New-Object System.Windows.Forms.RadioButton
$radSequential.AutoSize = $true
$radSequential.Text = Get-Text 'orderSequential'
$radSequential.Checked = ($script:WsConfig.order -eq 'sequential')
Add-WsRow $orderSection.Panel $radShuffle
Add-WsRow $orderSection.Panel $radSequential
[void]$outer.Controls.Add($orderSection.Box)

# Multiple screens (only when more than one screen is connected)
$radSame = $null
$radDifferent = $null
if ([System.Windows.Forms.Screen]::AllScreens.Length -gt 1) {
    $screensSection = New-WsSection (Get-Text 'screensGroupTitle')
    $radSame = New-Object System.Windows.Forms.RadioButton
    $radSame.AutoSize = $true
    $radSame.Text = Get-Text 'screensSame'
    $radSame.Checked = ($script:WsConfig.screens -eq 'same')
    $radDifferent = New-Object System.Windows.Forms.RadioButton
    $radDifferent.AutoSize = $true
    $radDifferent.Text = Get-Text 'screensDifferent'
    $radDifferent.Checked = ($script:WsConfig.screens -eq 'different')
    Add-WsRow $screensSection.Panel $radSame
    Add-WsRow $screensSection.Panel $radDifferent
    [void]$outer.Controls.Add($screensSection.Box)
}

# Wallpapers folder
$folderSection = New-WsSection (Get-Text 'folderGroupTitle')
$lblFolderPath = New-Object System.Windows.Forms.Label
$lblFolderPath.AutoSize = $false
$lblFolderPath.AutoEllipsis = $true
$lblFolderPath.Height = [int]($form.Font.Height * 1.6)
$toolTip = New-Object System.Windows.Forms.ToolTip
$lblFolderCount = New-Object System.Windows.Forms.Label
$lblFolderCount.AutoSize = $true

function Update-WsFolderLabels {
    $lblFolderPath.Text = $script:WsFolder
    $toolTip.SetToolTip($lblFolderPath, $script:WsFolder)
    if (-not (Test-Path -LiteralPath $script:WsFolder -PathType Container)) {
        $lblFolderCount.Text = Get-Text 'folderMissing'
        if ($script:btnStarter) { $script:btnStarter.Visible = $true }
        return
    }
    $count = (Get-WallpaperFiles $script:WsFolder).Count
    $lblFolderCount.Text = if ($count -eq 1) { Get-Text 'folderCountOne' } else { Get-Text 'folderCount' $count }
    if ($script:btnStarter) { $script:btnStarter.Visible = -not (Test-StarterPackComplete $script:WsFolder) }
}
Update-WsFolderLabels
Add-WsRow $folderSection.Panel $lblFolderPath -Fill
Add-WsRow $folderSection.Panel $lblFolderCount
$folderButtons = New-WsFlow
$btnOpenFolder = New-Object System.Windows.Forms.Button
$btnOpenFolder.AutoSize = $true
$btnOpenFolder.AutoSizeMode = 'GrowAndShrink'
$btnOpenFolder.Text = Get-Text 'openFolderButton'
$btnOpenFolder.Margin = New-Object System.Windows.Forms.Padding(0, 0, 8, 0)
$btnOpenFolder.Add_Click({
    [void][IO.Directory]::CreateDirectory($script:WsFolder)
    Start-Process $script:WsFolder
})
$btnChooseFolder = New-Object System.Windows.Forms.Button
$btnChooseFolder.AutoSize = $true
$btnChooseFolder.AutoSizeMode = 'GrowAndShrink'
$btnChooseFolder.Text = Get-Text 'chooseFolderButton'
$btnChooseFolder.Add_Click({
    $dialog = New-Object System.Windows.Forms.FolderBrowserDialog
    $dialog.Description = Get-Text 'chooseFolderDescription'
    $dialog.ShowNewFolderButton = $true
    if (Test-Path -LiteralPath $script:WsFolder) { $dialog.SelectedPath = $script:WsFolder }
    if ($dialog.ShowDialog($form) -eq [System.Windows.Forms.DialogResult]::OK) {
        $script:WsFolder = $dialog.SelectedPath
        Update-WsFolderLabels
    }
})
[void]$folderButtons.Controls.Add($btnOpenFolder)
[void]$folderButtons.Controls.Add($btnChooseFolder)
Add-WsRow $folderSection.Panel $folderButtons
[void]$outer.Controls.Add($folderSection.Box)

# Starter wallpapers and "Find more wallpapers"
$moreRow = New-WsFlow
$moreRow.Margin = New-Object System.Windows.Forms.Padding(0, 0, 0, 10)
$script:btnStarter = $null
$release = Read-Json (Join-Path $PSScriptRoot 'release.json')
if (-not $release) { $release = Read-Json (Join-Path $PSScriptRoot '..\packs\starter\release.json') }
if ($release -and $release.size_bytes -gt 0) {
    $script:btnStarter = New-Object System.Windows.Forms.Button
    $btnStarter = $script:btnStarter
    $btnStarter.AutoSize = $true
    $btnStarter.AutoSizeMode = 'GrowAndShrink'
    $btnStarter.Text = Get-Text 'starterButton' ('{0:N0}' -f ($release.size_bytes / 1MB))
    $btnStarter.Margin = New-Object System.Windows.Forms.Padding(0, 0, 8, 0)
    $btnStarter.Add_Click({
        if (-not (Show-WsMessage (Get-Text 'starterAsk' ('{0:N0}' -f ($release.size_bytes / 1MB))) -YesNo)) { return }
        $btnStarter.Enabled = $false
        # A separate process shows its own progress window, so this window stays responsive.
        $conhost = Join-Path $env:SystemRoot 'System32\conhost.exe'
        $p = Start-Process -FilePath $conhost -PassThru -ArgumentList '--headless', 'powershell.exe', '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File',
            "`"$PSScriptRoot\Get-StarterPack.ps1`"", '-Destination', "`"$(Join-Path $script:WsFolder 'Starter pack')`"", '-ShowDone'
        while (-not $p.HasExited) { [System.Windows.Forms.Application]::DoEvents(); Start-Sleep -Milliseconds 100 }
        $btnStarter.Enabled = $true
        Update-WsFolderLabels
    })
    $btnStarter.Visible = -not (Test-StarterPackComplete $script:WsFolder)
    [void]$moreRow.Controls.Add($btnStarter)
}
$btnFindMore = New-Object System.Windows.Forms.Button
$btnFindMore.AutoSize = $true
$btnFindMore.AutoSizeMode = 'GrowAndShrink'
$btnFindMore.Text = Get-Text 'findMoreButton'
$findMoreMenu = New-Object System.Windows.Forms.ContextMenuStrip
foreach ($page in @(@('findMoreSites', 'wallpaper-sites.md'), @('findMoreRecs', 'my-recommendations.md'))) {
    $item = $findMoreMenu.Items.Add((Get-Text $page[0]))
    $item.Tag = "$WsGithubPage/blob/main/docs/$($page[1])"
    $item.Add_Click({ param($s, $e) Start-Process $s.Tag })
}
$btnFindMore.Add_Click({ $findMoreMenu.Show($btnFindMore, 0, $btnFindMore.Height) })
[void]$moreRow.Controls.Add($btnFindMore)
[void]$outer.Controls.Add($moreRow)

# Pause automatic changes
$chkPaused = New-Object System.Windows.Forms.CheckBox
$chkPaused.AutoSize = $true
$chkPaused.Text = Get-Text 'pauseCheckbox'
$chkPaused.Checked = [bool]$script:WsConfig.paused
$chkPaused.Margin = New-Object System.Windows.Forms.Padding(3, 3, 3, 10)
[void]$outer.Controls.Add($chkPaused)

# Language
$languageRow = New-WsFlow
$languageRow.Margin = New-Object System.Windows.Forms.Padding(0, 0, 0, 14)
$lblLanguage = New-Object System.Windows.Forms.Label
$lblLanguage.AutoSize = $true
$lblLanguage.Text = Get-Text 'languageGroupTitle'
$lblLanguage.Margin = New-Object System.Windows.Forms.Padding(0, 6, 8, 0)
$cmbLanguage = New-Object System.Windows.Forms.ComboBox
$cmbLanguage.DropDownStyle = 'DropDownList'
$cmbLanguage.DisplayMember = 'Name'
foreach ($l in $languages) { [void]$cmbLanguage.Items.Add($l) }
$selected = $languages | Where-Object { $_.Code -eq $script:WsConfig.language } | Select-Object -First 1
$cmbLanguage.SelectedItem = if ($selected) { $selected } else { $languages[0] }
$cmbLanguage.Width = [int](16 * $form.Font.Height)
[void]$languageRow.Controls.Add($lblLanguage)
[void]$languageRow.Controls.Add($cmbLanguage)
[void]$outer.Controls.Add($languageRow)

# Buttons: Change wallpaper now / Save / Close
$buttonsFlow = New-WsFlow
$buttonsFlow.FlowDirection = 'RightToLeft'
$buttonsFlow.Margin = New-Object System.Windows.Forms.Padding(0, 0, 0, 10)
$btnClose = New-Object System.Windows.Forms.Button
$btnClose.AutoSize = $true
$btnClose.AutoSizeMode = 'GrowAndShrink'
$btnClose.Text = Get-Text 'closeButton'
$btnClose.Add_Click({ $form.Close() })
$btnSave = New-Object System.Windows.Forms.Button
$btnSave.AutoSize = $true
$btnSave.AutoSizeMode = 'GrowAndShrink'
$btnSave.Text = Get-Text 'saveButton'
$btnSave.Margin = New-Object System.Windows.Forms.Padding(0, 0, 8, 0)
$btnChangeNow = New-Object System.Windows.Forms.Button
$btnChangeNow.AutoSize = $true
$btnChangeNow.AutoSizeMode = 'GrowAndShrink'
$btnChangeNow.Text = Get-Text 'changeNowButton'
$btnChangeNow.Margin = New-Object System.Windows.Forms.Padding(0, 0, 8, 0)
$btnChangeNow.Add_Click({
    Start-Process -FilePath 'powershell.exe' -WindowStyle Hidden -ArgumentList `
        '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "`"$PSScriptRoot\Rotate.ps1`""
})
[void]$buttonsFlow.Controls.Add($btnClose)
[void]$buttonsFlow.Controls.Add($btnSave)
[void]$buttonsFlow.Controls.Add($btnChangeNow)
[void]$outer.Controls.Add($buttonsFlow)

# Links: Open log / About (at the very bottom)
$linksFlow = New-WsFlow
$lnkLog = New-Object System.Windows.Forms.LinkLabel
$lnkLog.AutoSize = $true
$lnkLog.Text = Get-Text 'openLogLink'
$lnkLog.Margin = New-Object System.Windows.Forms.Padding(0, 0, 16, 0)
$lnkLog.Add_LinkClicked({
    if (Test-Path -LiteralPath $WsLogPath) { Start-Process notepad.exe -ArgumentList "`"$WsLogPath`"" }
    else { [void](Show-WsMessage (Get-Text 'noLogYet')) }
})
$lnkAbout = New-Object System.Windows.Forms.LinkLabel
$lnkAbout.AutoSize = $true
$lnkAbout.Text = Get-Text 'aboutLink'
$lnkAbout.Add_LinkClicked({
    $version = $null
    try { $version = (Get-Content -LiteralPath (Join-Path $WsInstallDir 'VERSION') -Raw -ErrorAction Stop).Trim() } catch {}
    if (-not $version) { $version = Get-Text 'aboutDevBuild' }
    if (Show-WsMessage (Get-Text 'aboutBody' $version) -YesNo) { Start-Process $WsGithubPage }
})
[void]$linksFlow.Controls.Add($lnkLog)
[void]$linksFlow.Controls.Add($lnkAbout)
[void]$outer.Controls.Add($linksFlow)

# ---------- save ----------

$btnSave.Add_Click({
    $config = $script:WsConfig
    $config.mode = ($modeRadios.GetEnumerator() | Where-Object { $_.Value.Checked } | Select-Object -First 1).Key
    $config.intervalHours = [int]$numHours.Value
    $config.order = if ($radShuffle.Checked) { 'shuffle' } else { 'sequential' }
    if ($radSame) { $config.screens = if ($radSame.Checked) { 'same' } else { 'different' } }
    $config.wallpaperFolder = $script:WsFolder
    $config.paused = $chkPaused.Checked
    $languageChanged = $config.language -ne $cmbLanguage.SelectedItem.Code
    $config.language = $cmbLanguage.SelectedItem.Code
    Save-Config $config
    $script:WsConfig = $config
    $script:WsTexts = $null   # forget the cached language so the shortcut names and messages below use the new one
    Set-WindowseatSchedule -Mode $config.mode -IntervalHours $config.intervalHours
    Set-WsShortcuts $config.wallpaperFolder
    Write-Log "Settings saved: mode=$($config.mode) order=$($config.order) screens=$($config.screens) paused=$($config.paused) language=$($config.language)"
    [void](Show-WsMessage (Get-Text 'settingsSaved'))
    # The window's text was built once at startup, so open a fresh window in the new language.
    if ($languageChanged) {
        Start-Process -FilePath (Join-Path $env:SystemRoot 'System32\conhost.exe') -ArgumentList '--headless', 'powershell.exe', '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "`"$PSCommandPath`""
        $form.Close()
    }
})

[void]$form.ShowDialog()
