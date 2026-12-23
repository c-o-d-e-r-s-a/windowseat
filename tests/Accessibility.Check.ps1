# Launches the real src\App.ps1 against a scratch %LOCALAPPDATA% and walks its UI Automation tree (what Narrator reads).
# Needs a real desktop session, so it skips on CI and when the WindowSeat app is already open.
# Set WS_A11Y_REPORT=1 to print the full control list for every view.
if (-not (Get-Command Assert -ErrorAction SilentlyContinue)) { function Assert($Condition, [string]$Message) { if (-not $Condition) { throw "Assertion failed: $Message" } } }

if ($env:CI -or $env:GITHUB_ACTIONS) { Write-Host '  skipped: needs a desktop session (CI)'; return }
$probe = New-Object System.Threading.Mutex($false, 'Local\WindowseatApp')
$free = $probe.WaitOne(0)
if ($free) { $probe.ReleaseMutex() }
$probe.Dispose()
if (-not $free) { Write-Host '  skipped: the WindowSeat app is open; close it and run again'; return }

[void][Reflection.Assembly]::LoadWithPartialName('UIAutomationClient')
[void][Reflection.Assembly]::LoadWithPartialName('UIAutomationTypes')
[void][Reflection.Assembly]::LoadWithPartialName('System.Windows.Forms')
$uia = [Windows.Automation.AutomationElement]
$walker = [Windows.Automation.TreeWalker]::ControlViewWalker
$appScript = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..\src\App.ps1'))
$powershell = Join-Path ([Environment]::SystemDirectory) 'WindowsPowerShell\v1.0\powershell.exe'
$liveIds = 'WallStatus', 'SavedText', 'AboutStatus', 'WelcomeStatus'
$typesToName = 'Button', 'CheckBox', 'RadioButton', 'ComboBox', 'ListItem', 'Hyperlink', 'Edit', 'Text', 'TabItem'

function Get-TypeName($Element) { $Element.Current.ControlType.ProgrammaticName -replace '^ControlType\.', '' }

# Every element in the control view under $Root, with the names of the Group elements above it.
function Get-UiaControls($Root) {
    $stack = New-Object Collections.Stack
    $stack.Push(@($Root, @(), ''))
    while ($stack.Count) {
        $node = $stack.Pop()
        $element, $groups, $under = $node[0], $node[1], $node[2]
        $type = Get-TypeName $element
        # A collapsed page stays in the tree as offscreen, unfocusable elements; Narrator skips those, so do we. (Scrolled-out buttons are offscreen but still focusable.)
        $c = $element.Current
        $hidden = $c.IsOffscreen -and -not $c.IsKeyboardFocusable
        if ($element -ne $Root -and -not $hidden) {
            [pscustomobject]@{
                Type = $type; Name = $c.Name; Id = $c.AutomationId; Focusable = $c.IsKeyboardFocusable
                Enabled = $c.IsEnabled; Offscreen = $c.IsOffscreen; Under = $under; Groups = ($groups -join ' > '); Element = $element
            }
        }
        $below = if ($type -eq 'Group' -and $element.Current.Name) { @($groups) + $element.Current.Name } else { $groups }
        $nextUnder = if ($c.AutomationId) { $c.AutomationId } else { $under }
        $kids = @()
        for ($child = $walker.GetFirstChild($element); $child; $child = $walker.GetNextSibling($child)) { $kids += , $child }
        for ($i = $kids.Count - 1; $i -ge 0; $i--) { $stack.Push(@($kids[$i], $below, $nextUnder)) }
    }
}

# The audit rules: a spoken name for every control a person can reach, and a group title for radio buttons.
function Get-UiaProblems($Controls) {
    foreach ($c in $Controls) {
        if ($c.Focusable -and $c.Type -in $typesToName -and -not $c.Name.Trim()) { "$($c.Type) has no name (id '$($c.Id)')" }
        if ($c.Type -eq 'RadioButton' -and -not $c.Groups) { "RadioButton '$($c.Name)' is in no named group" }
        if ($c.Type -eq 'ComboBox' -and -not $c.Name.Trim()) { "ComboBox has no label (id '$($c.Id)')" }
        if ($c.Type -eq 'Image') { "Image is exposed to screen readers (id '$($c.Id)', name '$($c.Name)')" }
        if ($c.Type -eq 'Text' -and $c.Under -eq 'WallList') { "list item text '$($c.Name)' is read a second time after the item's own name" }
        if ($c.Id -eq 'Player' -and -not $c.Name.Trim()) { 'the preview player has no spoken name' }
    }
    foreach ($group in $Controls | Where-Object { $_.Type -eq 'ComboBox' } | Group-Object Name | Where-Object Count -gt 1) { "ComboBoxes share one name '$($group.Name)'" }
}

function Start-WsTestApp([string]$Profile) {
    $psi = New-Object Diagnostics.ProcessStartInfo $powershell, "-NoProfile -ExecutionPolicy Bypass -File `"$appScript`""
    $psi.UseShellExecute = $false
    $psi.EnvironmentVariables['LOCALAPPDATA'] = $Profile
    $process = [Diagnostics.Process]::Start($psi)
    $deadline = (Get-Date).AddSeconds(60)
    while ((Get-Date) -lt $deadline -and -not $process.HasExited) {
        $process.Refresh()
        if ($process.MainWindowHandle -ne [IntPtr]::Zero) { Start-Sleep -Milliseconds 1500; return $process }
        Start-Sleep -Milliseconds 300
    }
    if (-not $process.HasExited) { $process.Kill() }
    throw 'the app window did not open'
}

function Get-WsWindow($Process) { $Process.Refresh(); $uia::FromHandle($Process.MainWindowHandle) }

function Select-UiaItem($Window, [string]$Type, [string]$Name) {
    $item = Get-UiaControls $Window | Where-Object { $_.Type -eq $Type -and $_.Name -eq $Name } | Select-Object -First 1
    Assert $item "no $Type named '$Name'"
    $item.Element.GetCurrentPattern([Windows.Automation.SelectionItemPattern]::Pattern).Select()
    Start-Sleep -Milliseconds 700
    $item.Element
}

# Presses Tab from $Start until focus returns to where it began; returns the order visited.
function Get-TabOrder($Process, $Start, [int]$Max = 300) {
    # AppActivate brings the window to the front; a background process cannot do that through UI Automation alone.
    [void](New-Object -ComObject WScript.Shell).AppActivate($Process.Id)
    Start-Sleep -Milliseconds 400
    $Start.SetFocus()
    Start-Sleep -Milliseconds 300
    $order = @()
    $first = $null
    for ($i = 0; $i -lt $Max; $i++) {
        $focused = $uia::FocusedElement
        if ($focused.Current.ProcessId -ne $Process.Id) { throw 'focus left the app; keyboard check stopped so no keys go elsewhere' }
        $id = $focused.GetRuntimeId() -join '.'
        if ($i -eq 0) { $first = $id } elseif ($id -eq $first) { break }
        $order += [pscustomobject]@{ Type = Get-TypeName $focused; Name = $focused.Current.Name; Id = $focused.Current.AutomationId; Key = $id }
        [Windows.Forms.SendKeys]::SendWait('{TAB}')
        Start-Sleep -Milliseconds 120
    }
    $order
}

# Buttons, boxes and links that Tab never stopped on. (Lists and tab strips are one Tab stop; arrow keys move inside them.)
function Get-Unreachable($Controls, $Order) {
    $visited = @($Order | ForEach-Object { "$($_.Type)|$($_.Name)" })
    foreach ($c in $Controls) {
        if (-not ($c.Focusable -and $c.Enabled -and $c.Type -in 'Button', 'CheckBox', 'RadioButton', 'ComboBox', 'Hyperlink', 'Edit')) { continue }
        if ($visited -notcontains "$($c.Type)|$($c.Name)") { "$($c.Type) '$($c.Name)' (id '$($c.Id)')" }
    }
}

$work = Join-Path $env:TEMP "ws-a11y-$([guid]::NewGuid().ToString('N').Substring(0, 8))"
$problems = @()
# The .NET UI Automation client cannot read the LiveSetting property, so the source is checked instead: every status line is a polite live region and raises the event when its text changes.
$source = [IO.File]::ReadAllText($appScript, [Text.Encoding]::UTF8)
foreach ($id in $liveIds) { if ($source -notmatch "x:Name=`"$id`"[^>]*AutomationProperties\.LiveSetting=`"Polite`"") { $problems += "status text $id is not marked as a polite live region" } }
if ($source -notmatch "RaiseAutomationEvent\('LiveRegionChanged'\)") { $problems += 'status text changes do not raise LiveRegionChanged' }
$report = [ordered]@{}
try {
    $png = [Convert]::FromBase64String('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg==')
    function New-Profile([string]$Name, [bool]$Done) {
        $local = Join-Path $work $Name
        $data = Join-Path $local 'Windowseat'
        $walls = Join-Path $data 'Wallpapers'
        [void][IO.Directory]::CreateDirectory((Join-Path $walls 'Sub'))
        [IO.File]::WriteAllBytes((Join-Path $walls 'one.png'), $png)
        [IO.File]::WriteAllBytes((Join-Path $walls 'Sub\two.png'), $png)
        [IO.File]::WriteAllBytes((Join-Path $walls 'clip.mp4'), [byte[]](0..63))
        if ($Done) {
            [IO.File]::WriteAllText((Join-Path $data 'config.json'), '{"version":1}')
            [IO.File]::WriteAllText((Join-Path $data 'state.json'), '{"welcomeDone":true}')
        }
        $local
    }

    # --- welcome view ---
    $process = Start-WsTestApp (New-Profile 'fresh' $false)
    try {
        $window = Get-WsWindow $process
        $controls = @(Get-UiaControls $window)
        $report['welcome'] = $controls
        $problems += Get-UiaProblems $controls | ForEach-Object { "welcome: $_" }
        $welcomeStart = $controls | Where-Object { $_.Type -eq 'Button' -and $_.Id -eq 'WelcomeStart' } | Select-Object -First 1
        Assert $welcomeStart 'welcome view did not show'
        $order = Get-TabOrder $process $welcomeStart.Element
        $report['welcome tab order'] = $order
        $problems += Get-Unreachable $controls $order | ForEach-Object { "welcome: not reachable by Tab: $_" }
    } finally { if (-not $process.HasExited) { $process.Kill() }; $process.WaitForExit() }

    # --- main view, every page ---
    $process = Start-WsTestApp (New-Profile 'main' $true)
    try {
        $window = Get-WsWindow $process
        foreach ($page in 'Wallpapers', 'Settings', 'Find more wallpapers', 'About') {
            $nav = Select-UiaItem $window 'ListItem' $page
            if ($page -eq 'Find more wallpapers') {
                foreach ($tab in 'Best websites for wallpapers', 'My recommendations') {
                    [void](Select-UiaItem $window 'TabItem' $tab)
                    $controls = @(Get-UiaControls $window)
                    $report["$page / $tab"] = $controls
                    $problems += Get-UiaProblems $controls | ForEach-Object { "${page} / ${tab}: $_" }
                    $order = Get-TabOrder $process $nav
                    $problems += Get-Unreachable $controls $order | ForEach-Object { "${page} / ${tab}: not reachable by Tab: $_" }
                    if ($tab -eq 'My recommendations') {
                        # Each site button must leave only that site's cards (a card is named "<title>, <site>").
                        foreach ($site in 'pixabay.com', 'pexels.com') {
                            $chip = $controls | Where-Object { $_.Type -eq 'Button' -and $_.Name -eq $site } | Select-Object -First 1
                            Assert $chip "no button named '$site'"
                            $chip.Element.GetCurrentPattern([Windows.Automation.InvokePattern]::Pattern).Invoke()
                            Start-Sleep -Milliseconds 700
                            $cards = @(Get-UiaControls $window | Where-Object { $_.Type -eq 'Button' -and $_.Name -match ', \S+\.\w+$' })
                            if (-not $cards.Count -or @($cards | Where-Object { $_.Name -notlike "*, $site" }).Count) { $problems += "the $site button does not filter the recommendations" }
                        }
                    }
                }
                continue
            }
            $controls = @(Get-UiaControls $window)
            $report[$page] = $controls
            $problems += Get-UiaProblems $controls | ForEach-Object { "${page}: $_" }
            $order = Get-TabOrder $process $nav
            $report["$page tab order"] = $order
            $problems += Get-Unreachable $controls $order | ForEach-Object { "${page}: not reachable by Tab: $_" }
            if ($page -eq 'Settings') {
                # The time pickers only exist while their option is chosen (nothing is saved).
                foreach ($option in 'Once a day', 'Every few hours') {
                    [void](Select-UiaItem $window 'RadioButton' $option)
                    $controls = @(Get-UiaControls $window)
                    $report["Settings / $option"] = $controls
                    $problems += Get-UiaProblems $controls | ForEach-Object { "Settings / ${option}: $_" }
                }
            }
        }
        # Esc must not close the app or lose anything.
        $nav.SetFocus()
        [Windows.Forms.SendKeys]::SendWait('{ESC}')
        Start-Sleep -Milliseconds 500
        if ($process.HasExited) { $problems += 'Esc closed the app' }
    } finally { if (-not $process.HasExited) { $process.Kill() }; $process.WaitForExit() }
} finally {
    if (Test-Path -LiteralPath $work) { Remove-Item -LiteralPath $work -Recurse -Force -ErrorAction SilentlyContinue }
}

if ($env:WS_A11Y_REPORT) {
    foreach ($view in $report.Keys) {
        Write-Host "---- $view"
        $report[$view] | ForEach-Object { if ($_.Element) { '{0,-12} focus={1,-5} name=''{2}'' id={3} group=''{4}''' -f $_.Type, $_.Focusable, $_.Name, $_.Id, $_.Groups } else { '{0,-12} ''{1}'' id={2}' -f $_.Type, $_.Name, $_.Id } } | Write-Host
    }
}
if ($problems) { $problems | ForEach-Object { Write-Host "  $_" } }
Assert (-not $problems) "$(@($problems).Count) accessibility problems (listed above)"
