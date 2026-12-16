# Registers or removes the single "Windowseat" scheduled task (triggers per the Scheduling table in AGENTS.md).
param(
    [ValidateSet('unlock', 'daily', 'hours', 'signin', 'manual')]
    [string]$Mode,
    [ValidateRange(1, 24)]
    [int]$IntervalHours = 6,
    [string]$DailyTime = '09:00'
)

. "$PSScriptRoot\Common.ps1"

$WsTaskName = 'Windowseat'

# Per-user triggers need a UserId, or registering them needs admin (AGENTS.md, Windows fact 2).
function Get-WsUserId { "$env:USERDOMAIN\$env:USERNAME" }

function ConvertTo-WsXmlText([string]$Text) { [System.Security.SecurityElement]::Escape($Text) }

# Pure: builds the task XML for a mode without touching Task Scheduler. -InstallDir is a parameter (not $WsInstallDir) so tests can check escaping.
function Get-WsScheduleXml {
    param(
        [Parameter(Mandatory)]
        [ValidateSet('unlock', 'daily', 'hours', 'signin', 'manual')]
        [string]$Mode,
        [ValidateRange(1, 24)]
        [int]$IntervalHours = 6,
        [string]$DailyTime = '09:00',
        [string]$InstallDir = $WsInstallDir
    )

    $userId = ConvertTo-WsXmlText (Get-WsUserId)
    $conhost = ConvertTo-WsXmlText "$WsSystemDir\conhost.exe"
    $powershell = ConvertTo-WsXmlText $WsPowerShell
    $scriptPath = ConvertTo-WsXmlText (Join-Path $InstallDir 'Rotate.ps1')
    $enabled = if ($Mode -eq 'manual') { 'false' } else { 'true' }

    # Every mode except signin-only also rotates on sign-in and on unlock (Windows fact 1: unlock, not S3 wake, is what fires).
    $triggers = [System.Collections.Generic.List[string]]::new()
    $triggers.Add("<LogonTrigger><UserId>$userId</UserId><Delay>PT30S</Delay></LogonTrigger>")
    if ($Mode -ne 'signin') {
        $triggers.Add("<SessionStateChangeTrigger><UserId>$userId</UserId><StateChange>SessionUnlock</StateChange></SessionStateChangeTrigger>")
    }
    if ($Mode -eq 'daily') {
        if (-not (Test-WsDailyTime $DailyTime)) { $DailyTime = '09:00' }
        $parts = $DailyTime.Split(':')
        $hh = '{0:D2}' -f [int]$parts[0]
        $mm = '{0:D2}' -f [int]$parts[1]
        $triggers.Add("<CalendarTrigger><StartBoundary>2024-01-01T${hh}:${mm}:00</StartBoundary><ScheduleByDay><DaysInterval>1</DaysInterval></ScheduleByDay></CalendarTrigger>")
    }
    if ($Mode -eq 'hours') {
        $triggers.Add("<TimeTrigger><StartBoundary>2024-01-01T00:00:00</StartBoundary><Repetition><Interval>PT${IntervalHours}H</Interval><StopAtDurationEnd>false</StopAtDurationEnd></Repetition></TimeTrigger>")
    }

    @"
<?xml version="1.0" encoding="UTF-16"?>
<Task version="1.2" xmlns="http://schemas.microsoft.com/windows/2004/02/mit/task">
  <RegistrationInfo>
    <URI>\$WsTaskName</URI>
  </RegistrationInfo>
  <Principals>
    <Principal id="Author">
      <UserId>$userId</UserId>
      <LogonType>InteractiveToken</LogonType>
      <RunLevel>LeastPrivilege</RunLevel>
    </Principal>
  </Principals>
  <Settings>
    <MultipleInstancesPolicy>IgnoreNew</MultipleInstancesPolicy>
    <DisallowStartIfOnBatteries>false</DisallowStartIfOnBatteries>
    <StopIfGoingOnBatteries>false</StopIfGoingOnBatteries>
    <Enabled>$enabled</Enabled>
  </Settings>
  <Triggers>
    $($triggers -join "`r`n    ")
  </Triggers>
  <Actions Context="Author">
    <Exec>
      <Command>$conhost</Command>
      <Arguments>--headless "$powershell" -NoProfile -ExecutionPolicy Bypass -File "$scriptPath" -Auto</Arguments>
    </Exec>
  </Actions>
</Task>
"@
}

function Set-WindowseatSchedule {
    param(
        [Parameter(Mandatory)]
        [ValidateSet('unlock', 'daily', 'hours', 'signin', 'manual')]
        [string]$Mode,
        [ValidateRange(1, 24)]
        [int]$IntervalHours = 6,
        [string]$DailyTime = '09:00'
    )
    $xml = Get-WsScheduleXml -Mode $Mode -IntervalHours $IntervalHours -DailyTime $DailyTime
    Register-ScheduledTask -TaskName $WsTaskName -Xml $xml -Force | Out-Null
    $dailyNote = if ($Mode -eq 'daily') { " dailyTime=$DailyTime" } else { '' }
    Write-Log "Schedule set: mode=$Mode intervalHours=$IntervalHours$dailyNote"
}

function Remove-WindowseatSchedule {
    Unregister-ScheduledTask -TaskName $WsTaskName -Confirm:$false -ErrorAction SilentlyContinue
    Write-Log 'Schedule removed'
}

if ($MyInvocation.InvocationName -eq '.') { return }
if ($Mode) { Set-WindowseatSchedule -Mode $Mode -IntervalHours $IntervalHours -DailyTime $DailyTime }
