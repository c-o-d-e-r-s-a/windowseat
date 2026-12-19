# Maintainer tool. Installs the Store package on this machine the way a Store user receives it, walks the whole
# lifecycle (first launch, Store update, Store removal), and puts back whatever was installed before.
#
# Any existing install is moved aside rather than installed over: a Store user has no unins000.exe, and Rotate.ps1's
# package guards deliberately stand down when they find one, so testing on top of an Inno install proves nothing.
#
# Two moments need an administrator: trusting the throwaway certificate and deleting it again. Everything after that
# runs as the normal user, exactly as a Store install does.
param(
    [string]$Package = 'dist\Windowseat.msix',
    [string]$UpdatePackage,                      # a second package with a higher version; without it the update check is skipped
    [int]$TimeoutSeconds = 120
)

$ErrorActionPreference = 'Stop'
$repo = Split-Path $PSScriptRoot -Parent
# A transcript, because the run pauses for the welcome screen and is meant to be read afterwards.
$transcript = Join-Path $env:TEMP ('ws-msixtest-' + (Get-Date -Format 'yyyyMMdd-HHmmss') + '.log')
try { Start-Transcript -LiteralPath $transcript | Out-Null } catch { $transcript = $null }
. "$repo\src\Common.ps1"
# Install.ps1 as well, for $WsStartMenuDir; both guard their main block when dot-sourced. Its param() names
# ($Mode, $Silent, $StarterPack, $FromPackage) get rebound here, so never reuse them below.
. "$repo\src\Install.ps1"
[void][Reflection.Assembly]::Load('System.IO.Compression, Version=4.0.0.0, Culture=neutral, PublicKeyToken=b77a5c561934e089')
[void][Reflection.Assembly]::Load('System.IO.Compression.FileSystem, Version=4.0.0.0, Culture=neutral, PublicKeyToken=b77a5c561934e089')

$script:Failed = @()

function Write-Step([string]$Text) { Write-Host "`n=== $Text ===" -ForegroundColor Cyan }

function Write-Result([string]$What, $Ok, [string]$Detail = '') {
    if ($Ok) { Write-Host "  PASS  $What" -ForegroundColor Green; return }
    Write-Host ('  FAIL  ' + $What + $(if ($Detail) { " ($Detail)" } else { '' })) -ForegroundColor Red
    $script:Failed += $What
}

function Wait-Until([scriptblock]$Condition, [int]$Seconds) {
    $deadline = (Get-Date).AddSeconds($Seconds)
    do {
        if (& $Condition) { return $true }
        Start-Sleep -Seconds 2
    } while ((Get-Date) -lt $deadline)
    $false
}

function Read-MsixEntry([string]$MsixPath, [string]$Entry) {
    $zip = [IO.Compression.ZipFile]::OpenRead($MsixPath)
    try {
        $item = $zip.Entries | Where-Object { ($_.FullName -replace '\\', '/') -eq $Entry }
        if (-not $item) { return $null }
        $reader = New-Object IO.StreamReader($item.Open())
        try { $reader.ReadToEnd() } finally { $reader.Dispose() }
    } finally { $zip.Dispose() }
}

function Get-MsixVersion([string]$MsixPath) {
    $manifest = Read-MsixEntry $MsixPath 'AppxManifest.xml'
    if ($manifest -notmatch '<Identity\s+Name="([^"]+)"\s+Publisher="([^"]+)"\s+Version="([^"]+)"') { throw "No Identity in $MsixPath" }
    [pscustomobject]@{ Name = $Matches[1]; Publisher = $Matches[2]; Version = $Matches[3] }
}

# signtool is not part of the App Certification Kit feature, so take it from the same pinned NuGet package Build-Msix uses.
function Get-SignTool([string]$WorkDir) {
    $nupkg = Join-Path $WorkDir 'sdk.zip'
    [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
    Invoke-WebRequest -UseBasicParsing -OutFile $nupkg `
        -Uri 'https://api.nuget.org/v3-flatcontainer/microsoft.windows.sdk.buildtools/10.0.28000.2957/microsoft.windows.sdk.buildtools.10.0.28000.2957.nupkg'
    if ((Get-FileHash -LiteralPath $nupkg -Algorithm SHA256).Hash -ne 'B7163FC6F636172726D0985963E4F7F11C41AFE1C7FDFE78F8051877360ED696') {
        throw 'SDK BuildTools hash mismatch'
    }
    Expand-Archive -LiteralPath $nupkg -DestinationPath "$WorkDir\sdk"
    Join-Path $WorkDir 'sdk\bin\10.0.28000.0\x64\signtool.exe'
}

function Invoke-Elevated([string]$FilePath, [string[]]$Arguments) {
    $p = Start-Process -FilePath $FilePath -ArgumentList $Arguments -Verb RunAs -PassThru -WindowStyle Hidden
    $p.WaitForExit()
    $p.ExitCode
}

function Get-AppWindowProcess {
    $title = Get-Text 'appName'
    @(Get-Process -Name powershell -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowTitle -eq $title })
}

function Move-Aside([string]$Path, [string]$Destination) {
    # An empty path here would mean a folder silently never gets backed up.
    if (-not $Path) { throw 'Move-Aside was given an empty path' }
    if (-not [IO.Directory]::Exists($Path)) { return }
    Move-Item -LiteralPath $Path -Destination $Destination
}

function Restore-Install([string]$Backup) {
    Write-Step 'Putting the earlier install back'
    foreach ($pair in @(
        @{ From = Join-Path $Backup 'Programs-Windowseat';  To = $WsInstallDir }
        @{ From = Join-Path $Backup 'Windowseat';           To = $WsDataDir }
        @{ From = Join-Path $Backup 'StartMenu-WindowSeat'; To = $WsStartMenuDir }
    )) {
        if (-not [IO.Directory]::Exists($pair.From)) { continue }
        if ([IO.Directory]::Exists($pair.To)) { Remove-Item -LiteralPath $pair.To -Recurse -Force }
        Move-Item -LiteralPath $pair.From -Destination $pair.To
        Write-Host "  restored $($pair.To)"
    }
    $taskXml = Join-Path $Backup 'task.xml'
    if ([IO.File]::Exists($taskXml)) {
        Unregister-ScheduledTask -TaskName 'Windowseat' -Confirm:$false -ErrorAction SilentlyContinue
        [void](Register-ScheduledTask -TaskName 'Windowseat' -Xml ([IO.File]::ReadAllText($taskXml)) -Force)
        Write-Host '  restored the Windowseat scheduled task'
    }
}

# ---------- preflight ----------

Write-Step 'Preflight'
if (-not [IO.Path]::IsPathRooted($Package)) { $Package = Join-Path $repo $Package }
if ($UpdatePackage -and -not [IO.Path]::IsPathRooted($UpdatePackage)) { $UpdatePackage = Join-Path $repo $UpdatePackage }
if (-not [IO.File]::Exists($Package)) { throw "No package at $Package. Run tools\Build-Msix.ps1 first." }

$base = Get-MsixVersion $Package
$repoManifest = [IO.File]::ReadAllText((Join-Path $repo 'packaging\msix\AppxManifest.xml'))
if ($repoManifest -notmatch '<Identity\s+Name="([^"]+)"\s+Publisher="([^"]+)"') { throw 'No Identity in the repo manifest' }
$repoName, $repoPublisher = $Matches[1], $Matches[2]
Write-Result 'package Identity/Name matches Common.ps1' ($base.Name -ceq $WsPackageName) $base.Name
Write-Result 'package Identity/Name matches the repo manifest' ($base.Name -ceq $repoName)
Write-Result 'package Publisher matches the repo manifest' ($base.Publisher -ceq $repoPublisher) $base.Publisher
Write-Result 'package version revision is 0 (the Store reserves it)' ($base.Version -match '\.0\z') $base.Version
Write-Host "  testing $Package ($($base.Version))"

if ($UpdatePackage) {
    $next = Get-MsixVersion $UpdatePackage
    Write-Result 'update package has a higher version' ([version]$next.Version -gt [version]$base.Version) "$($next.Version) vs $($base.Version)"
}
Write-Result 'install, data and Start menu paths all resolved' ([bool]$WsInstallDir -and [bool]$WsDataDir -and [bool]$WsStartMenuDir)
if ((Get-AppWindowProcess).Count) { throw 'The WindowSeat app is open. Close it and run this again.' }
if ($script:Failed.Count) { throw 'Preflight failed; nothing was changed.' }

$work = Join-Path $env:TEMP ('ws-msixtest-work-' + [guid]::NewGuid())
$backup = Join-Path $env:TEMP ('ws-msixtest-backup-' + (Get-Date -Format 'yyyyMMdd-HHmmss'))
[void][IO.Directory]::CreateDirectory($work)
[void][IO.Directory]::CreateDirectory($backup)
$certDeleted = $false
$thumbprint = $null
# Nothing under the real paths may be deleted until the earlier install is provably out of the way.
$cleared = $false

try {
    # ---------- back up and clear the machine ----------

    Write-Step "Backing up the current install to $backup"
    $task = Get-ScheduledTask -TaskName 'Windowseat' -ErrorAction SilentlyContinue
    if ($task) {
        [IO.File]::WriteAllText((Join-Path $backup 'task.xml'), (Export-ScheduledTask -TaskName 'Windowseat'))
        Unregister-ScheduledTask -TaskName 'Windowseat' -Confirm:$false
        Write-Host '  saved and removed the scheduled task'
    }
    Move-Aside $WsInstallDir   (Join-Path $backup 'Programs-Windowseat')
    Move-Aside $WsDataDir      (Join-Path $backup 'Windowseat')
    Move-Aside $WsStartMenuDir (Join-Path $backup 'StartMenu-WindowSeat')
    $cleared = -not ([IO.Directory]::Exists($WsInstallDir) -or [IO.Directory]::Exists($WsDataDir) -or [IO.Directory]::Exists($WsStartMenuDir))
    Write-Result 'machine is clear of any earlier install' $cleared
    if (-not $cleared) { throw 'Could not move the earlier install aside; stopping before anything is deleted.' }

    # ---------- sign and trust ----------

    Write-Step 'Signing the package with a throwaway certificate'
    $signtool = Get-SignTool $work
    $cert = New-SelfSignedCertificate -Type Custom -Subject $base.Publisher -KeyUsage DigitalSignature `
        -CertStoreLocation 'Cert:\CurrentUser\My' -TextExtension @('2.5.29.37={text}1.3.6.1.5.5.7.3.3', '2.5.29.19={text}')
    $thumbprint = $cert.Thumbprint
    $cer = Join-Path $work 'test.cer'
    [void](Export-Certificate -Cert $cert -FilePath $cer)

    # A sideloaded package is only trusted when its signer is in the machine's TrustedPeople store; the user store is
    # rejected with 0x800B0109. This is the first of the two prompts.
    Write-Host '  an administrator prompt will appear: trusting the test certificate' -ForegroundColor Yellow
    $rc = Invoke-Elevated 'certutil.exe' @('-addstore', '-f', 'TrustedPeople', "`"$cer`"")
    Write-Result 'test certificate trusted machine-wide' ($rc -eq 0) "certutil exit $rc"

    # Sign copies. The packages in dist\ must stay unsigned: Partner Center expects the unsigned build, and the
    # Store does the real signing.
    $signed = @{}
    foreach ($msix in @($Package, $UpdatePackage | Where-Object { $_ })) {
        $copy = Join-Path $work ([IO.Path]::GetFileName($msix))
        Copy-Item -LiteralPath $msix -Destination $copy
        & $signtool sign /fd SHA256 /sha1 $thumbprint /s My $copy | Out-Null
        if ($LASTEXITCODE -ne 0) { throw "signtool failed on $msix" }
        $signed[$msix] = $copy
    }
    $signedPackage = $signed[$Package]
    $signedUpdate = if ($UpdatePackage) { $signed[$UpdatePackage] }
    Write-Host "  signed copies written to $work (dist\ left unsigned)"

    # ---------- install and first launch ----------

    Write-Step 'Installing the package'
    Add-AppxPackage -Path $signedPackage
    $pkg = @(Get-AppxPackage -Name $WsPackageName)
    Write-Result 'exactly one package is installed' ($pkg.Count -eq 1) "found $($pkg.Count)"
    Write-Result 'package family name matches Common.ps1' ($pkg[0].PackageFamilyName -ceq $WsPackageFamily) $pkg[0].PackageFamilyName
    Write-Result 'installed version matches the manifest' ("$($pkg[0].Version)" -eq $base.Version) "$($pkg[0].Version)"
    Write-Result 'nothing was written to the real paths yet' (-not [IO.Directory]::Exists($WsInstallDir))

    Write-Step 'First launch (this is the welcome screen a new user sees)'
    Start-Process "shell:AppsFolder\$WsPackageFamily!WindowSeat"
    Write-Result 'the app window opened' (Wait-Until { (Get-AppWindowProcess).Count -gt 0 } $TimeoutSeconds)
    $packageJson = Join-Path $WsInstallDir 'package.json'
    Write-Result 'program files were synced out of the package' (Wait-Until { [IO.File]::Exists($packageJson) } $TimeoutSeconds)

    $record = Read-Json $packageJson
    Write-Result 'package.json records the right family name' ($record.packageFamilyName -ceq $WsPackageFamily)
    Write-Result 'package.json records the installed version' ($record.version -eq $base.Version) "$($record.version)"
    Write-Result 'Rotate.ps1 accepts the package.json it wrote' (Test-WsPackageRecord $record)

    $mismatched = @()
    foreach ($file in Get-ChildItem -LiteralPath (Join-Path $pkg[0].InstallLocation 'src') -File) {
        $copy = Join-Path $WsInstallDir $file.Name
        if (-not [IO.File]::Exists($copy) -or
            (Get-FileHash -LiteralPath $copy -Algorithm SHA256).Hash -ne (Get-FileHash -LiteralPath $file.FullName -Algorithm SHA256).Hash) {
            $mismatched += $file.Name
        }
    }
    Write-Result 'every src file matches the copy in the package' (-not $mismatched.Count) ($mismatched -join ', ')
    Write-Result 'no uninstaller is present (a Store install has none)' (-not (Get-ChildItem -LiteralPath $WsInstallDir -Filter 'unins*.exe' -File))

    $appLink = Join-Path $WsStartMenuDir ((Get-Text 'shortcutSettings') + '.lnk')
    $changeLink = Join-Path $WsStartMenuDir ((Get-Text 'shortcutChangeNow') + '.lnk')
    $folderLink = Join-Path $WsStartMenuDir ((Get-Text 'shortcutMyWallpapers') + '.lnk')
    Write-Result '"Change wallpaper now" shortcut created' ([IO.File]::Exists($changeLink))
    Write-Result '"My wallpapers" shortcut created' ([IO.File]::Exists($folderLink))
    Write-Result 'no duplicate app shortcut (the Store provides the Start entry)' (-not [IO.File]::Exists($appLink))

    Write-Host "`n  >> In the app: go through the welcome screen and click Start." -ForegroundColor Yellow
    Read-Host '  Press Enter here once the welcome screen is finished'

    Write-Result 'the welcome registered the scheduled task' ([bool](Get-ScheduledTask -TaskName 'Windowseat' -ErrorAction SilentlyContinue))
    Write-Result 'state.json records that the welcome finished' ((Get-State).welcomeDone -eq $true)
    # A welcome that leaves the starter-pack box unticked has nothing to set yet, which is correct behaviour, so
    # either a confirmed change or the empty-folder message counts.
    $rotated = Wait-Until { (Get-Content -LiteralPath $WsLogPath -ErrorAction SilentlyContinue) -match 'Wallpaper changed' } 30
    $emptyFolder = (Get-Content -LiteralPath $WsLogPath -ErrorAction SilentlyContinue) -match 'No wallpapers found'
    Write-Result 'the welcome ran a rotation' ($rotated -or $emptyFolder) 'neither a wallpaper change nor an empty folder was logged'
    if (-not $rotated) { Write-Host '  note: the wallpaper folder was empty, so there was nothing to set' -ForegroundColor DarkGray }

    foreach ($p in Get-AppWindowProcess) { [void]$p.CloseMainWindow() }
    Write-Result 'the app leaves no process behind' (Wait-Until { -not (Get-AppWindowProcess).Count } 30)

    # ---------- Store update ----------

    if ($UpdatePackage) {
        Write-Step "Store update to $($next.Version)"
        Add-AppxPackage -Path $signedUpdate
        Write-Result 'the newer package is installed' ("$((Get-AppxPackage -Name $WsPackageName).Version)" -eq $next.Version)
        Write-Result 'package.json still records the old version' ((Read-Json $packageJson).version -eq $base.Version)

        Start-ScheduledTask -TaskName 'Windowseat'
        Write-Result 'the scheduled run refreshed the copy' (Wait-Until { (Read-Json $packageJson).version -eq $next.Version } $TimeoutSeconds) `
            "package.json says $((Read-Json $packageJson).version)"
        Write-Result 'the refresh was logged' ((Get-Content -LiteralPath $WsLogPath) -match 'MSIX package updated')
    } else {
        Write-Host '  (skipped: no -UpdatePackage given)' -ForegroundColor DarkGray
    }

    # ---------- Store removal ----------

    Write-Step 'Store removal and cleanup'
    Remove-AppxPackage -Package (Get-AppxPackage -Name $WsPackageName).PackageFullName
    Write-Result 'the package is gone' (-not (Get-AppxPackage -Name $WsPackageName))
    Write-Result 'the program folder survives until the next scheduled run' ([IO.Directory]::Exists($WsInstallDir))

    Start-ScheduledTask -TaskName 'Windowseat'
    Write-Result 'the scheduled run removed the program folder' (Wait-Until { -not [IO.Directory]::Exists($WsInstallDir) } $TimeoutSeconds)
    Write-Result 'the scheduled task unregistered itself' (Wait-Until { -not (Get-ScheduledTask -TaskName 'Windowseat' -ErrorAction SilentlyContinue) } 30)
    Write-Result 'the Start menu folder is gone' (-not [IO.Directory]::Exists($WsStartMenuDir))
    Write-Result 'config, state and log are gone' (-not [IO.File]::Exists($WsConfigPath) -and -not [IO.File]::Exists($WsStatePath) -and -not [IO.File]::Exists($WsLogPath))
} finally {
    Write-Step 'Cleaning up'
    if (Get-AppxPackage -Name $WsPackageName -ErrorAction SilentlyContinue) {
        Remove-AppxPackage -Package (Get-AppxPackage -Name $WsPackageName).PackageFullName -ErrorAction SilentlyContinue
    }
    if ($cleared) {
        foreach ($leftover in $WsInstallDir, $WsDataDir, $WsStartMenuDir) {
            if ([IO.Directory]::Exists($leftover)) { Remove-Item -LiteralPath $leftover -Recurse -Force -ErrorAction SilentlyContinue }
        }
        Unregister-ScheduledTask -TaskName 'Windowseat' -Confirm:$false -ErrorAction SilentlyContinue
    }

    if ($thumbprint) {
        Remove-Item -LiteralPath "Cert:\CurrentUser\My\$thumbprint" -Force -ErrorAction SilentlyContinue
        Write-Host '  a second administrator prompt will appear: deleting the test certificate' -ForegroundColor Yellow
        $certDeleted = (Invoke-Elevated 'certutil.exe' @('-delstore', 'TrustedPeople', $thumbprint)) -eq 0
        Write-Host "  test certificate removed from TrustedPeople: $certDeleted"
    }
    Restore-Install $backup
    if ([IO.Directory]::Exists($work)) { Remove-Item -LiteralPath $work -Recurse -Force -ErrorAction SilentlyContinue }

    Write-Host ''
    if ($script:Failed.Count) {
        Write-Host "FAILED: $($script:Failed.Count) check(s)" -ForegroundColor Red
        $script:Failed | ForEach-Object { Write-Host "  - $_" -ForegroundColor Red }
    } else {
        Write-Host 'All checks passed.' -ForegroundColor Green
    }
    Write-Host "Backup of the earlier install: $backup (delete it once you are happy)"
    if ($transcript) { try { Stop-Transcript | Out-Null } catch {} }
}
exit $(if ($script:Failed.Count) { 1 } else { 0 })
