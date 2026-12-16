. "$PSScriptRoot\..\src\Common.ps1"

# Test-WsPackageRemoved / Test-WsPackageUpdated take a fake Get-AppxPackage result, never calling Get-AppxPackage itself.
Assert (Test-WsPackageRemoved $null) 'no package means removed'
Assert (-not (Test-WsPackageRemoved ([pscustomobject]@{ Version = [version]'1.0.0.0' }))) 'a package means not removed'

Assert (-not (Test-WsPackageUpdated $null '1.0.0.0')) 'no package is never "updated"'
Assert (-not (Test-WsPackageUpdated ([pscustomobject]@{ Version = [version]'1.0.0.0' }) '1.0.0.0')) 'same version is not an update'
Assert (-not (Test-WsPackageUpdated ([pscustomobject]@{ Version = [version]'1.0.0.0' }) '1.0.1.0')) 'older installed package is not an update'
Assert (Test-WsPackageUpdated ([pscustomobject]@{ Version = [version]'1.0.1.0' }) '1.0.0.0') 'newer installed package is an update'
Assert (-not (Test-WsPackageUpdated ([pscustomobject]@{ Version = [version]'1.0.0.0' }) 'not a version')) 'corrupt recorded version does not throw'

# Test-WsRunningFromPackage is by path (package identity is gone by the time PowerShell starts; see Common.ps1).
$fakePackage = [pscustomobject]@{ InstallLocation = 'C:\Program Files\WindowsApps\SaadAgaria.WindowSeat_1.0.0.0_neutral__abc123' }
Assert (Test-WsRunningFromPackage 'C:\Program Files\WindowsApps\SaadAgaria.WindowSeat_1.0.0.0_neutral__abc123\src' $fakePackage) 'script root inside the package is detected'
Assert (Test-WsRunningFromPackage 'C:\Program Files\WindowsApps\SaadAgaria.WindowSeat_1.0.0.0_neutral__abc123\src\' $fakePackage) 'trailing slash is tolerated'
Assert (-not (Test-WsRunningFromPackage "$env:LOCALAPPDATA\Programs\Windowseat" $fakePackage)) 'the stable install-dir copy is not "from the package"'
Assert (-not (Test-WsRunningFromPackage 'C:\Program Files\WindowsApps\SaadAgaria.WindowSeat_1.0.0.0_neutral__abc123\src' $null)) 'no installed package means not running from it'
Assert (-not (Test-WsRunningFromPackage $null $fakePackage)) 'no script root does not throw'
