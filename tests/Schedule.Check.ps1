. "$PSScriptRoot\..\src\Schedule.ps1"

$installDir = 'C:\Fake Install Dir'

foreach ($mode in 'unlock', 'daily', 'hours', 'signin', 'manual') {
    $xmlText = Get-WsScheduleXml -Mode $mode -IntervalHours 3 -InstallDir $installDir
    [xml]$xml = $xmlText

    Assert ($xml.Task.RegistrationInfo.URI -eq '\Windowseat') "$mode : task name"
    Assert ($xml.Task.Actions.Exec.Command -eq "$([Environment]::SystemDirectory)\conhost.exe") "$mode : action runs system conhost"
    Assert ($xml.Task.Actions.Exec.Arguments.StartsWith("--headless `"$([Environment]::SystemDirectory)\WindowsPowerShell\v1.0\powershell.exe`" ")) "$mode : full PowerShell path"
    Assert ($xml.Task.Actions.Exec.Arguments -like '*--headless*powershell.exe*-File*"C:\Fake Install Dir\Rotate.ps1"*-Auto*') "$mode : action targets Rotate.ps1 -Auto in the install dir"
    Assert ($xml.Task.Principals.Principal.LogonType -eq 'InteractiveToken') "$mode : interactive token"
    Assert ($xml.Task.Principals.Principal.RunLevel -eq 'LeastPrivilege') "$mode : least privilege"
    Assert ($xml.Task.Principals.Principal.UserId -eq "$env:USERDOMAIN\$env:USERNAME") "$mode : principal scoped to the current user"
    Assert ($xml.Task.Settings.MultipleInstancesPolicy -eq 'IgnoreNew') "$mode : ignores a new instance if already running"
    Assert ($xml.Task.Settings.DisallowStartIfOnBatteries -eq 'false') "$mode : runs on battery"
    Assert ($xml.Task.Settings.StopIfGoingOnBatteries -eq 'false') "$mode : does not stop on battery"

    $t = $xml.Task.Triggers
    switch ($mode) {
        'unlock' {
            Assert ($t.LogonTrigger.UserId -and $t.LogonTrigger.Delay -eq 'PT30S') 'unlock: sign-in trigger, scoped, delayed'
            Assert ($t.SessionStateChangeTrigger.UserId -and $t.SessionStateChangeTrigger.StateChange -eq 'SessionUnlock') 'unlock: session-unlock trigger, scoped'
            Assert (-not $t.CalendarTrigger -and -not $t.TimeTrigger) 'unlock: no daily/hours trigger'
            Assert ($xml.Task.Settings.Enabled -eq 'true') 'unlock: enabled'
        }
        'daily' {
            Assert ($t.LogonTrigger -and $t.SessionStateChangeTrigger) 'daily: sign-in and unlock triggers also present'
            Assert ($t.CalendarTrigger.StartBoundary -match 'T09:00:00$') 'daily: default fires at 09:00'
            Assert ($t.CalendarTrigger.ScheduleByDay.DaysInterval -eq '1') 'daily: every day'
            Assert (-not $t.TimeTrigger) 'daily: no hours trigger'
            Assert ($xml.Task.Settings.Enabled -eq 'true') 'daily: enabled'
        }
        'hours' {
            Assert ($t.LogonTrigger -and $t.SessionStateChangeTrigger) 'hours: sign-in and unlock triggers also present'
            Assert ($t.TimeTrigger.Repetition.Interval -eq 'PT3H') 'hours: repeats every intervalHours'
            Assert (-not $t.CalendarTrigger) 'hours: no daily trigger'
            Assert ($xml.Task.Settings.Enabled -eq 'true') 'hours: enabled'
        }
        'signin' {
            Assert ($t.LogonTrigger -and -not $t.SessionStateChangeTrigger -and -not $t.CalendarTrigger -and -not $t.TimeTrigger) 'signin: sign-in trigger only'
            Assert ($xml.Task.Settings.Enabled -eq 'true') 'signin: enabled'
        }
        'manual' {
            Assert ($xml.Task.Settings.Enabled -eq 'false') 'manual: registered disabled, not deleted'
        }
    }
}

[xml]$dailyCustom = Get-WsScheduleXml -Mode 'daily' -DailyTime '17:45' -InstallDir $installDir
Assert ($dailyCustom.Task.Triggers.CalendarTrigger.StartBoundary -match 'T17:45:00$') 'daily: custom dailyTime in calendar trigger'
Assert ((Get-WsScheduleXml -Mode 'daily' -DailyTime 'bad' -InstallDir $installDir) -match 'T09:00:00</StartBoundary>') 'daily: invalid dailyTime falls back to 09:00'

Assert ((Get-WsScheduleXml -Mode 'hours' -IntervalHours 1 -InstallDir $installDir) -match '<Interval>PT1H</Interval>') 'hours: interval 1'
Assert ((Get-WsScheduleXml -Mode 'hours' -IntervalHours 24 -InstallDir $installDir) -match '<Interval>PT24H</Interval>') 'hours: interval 24'

# An install dir with XML-unsafe characters must be escaped, not break the document or inject markup.
$trickyDir = 'C:\We&ird <Dir> "quote'' app'
$xmlText = Get-WsScheduleXml -Mode 'signin' -InstallDir $trickyDir
[xml]$xml = $xmlText   # throws if not well-formed
Assert ($xml.Task.Actions.Exec.Arguments -like "*$trickyDir\Rotate.ps1*") 'tricky install dir round-trips through XML escaping'
