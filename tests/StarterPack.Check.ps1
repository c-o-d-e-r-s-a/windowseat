# Starter pack safety: URL allow-list, hash check, and zip extraction. No network; all files live under %TEMP%.
. "$PSScriptRoot\..\src\Get-StarterPack.ps1"

$tmp = Join-Path ([IO.Path]::GetTempPath()) "ws-pack-check-$([guid]::NewGuid().ToString('N'))"
[void][IO.Directory]::CreateDirectory($tmp)
$WsLogPath = Join-Path $tmp 'test.log'   # keep the real log clean
try {
    # URL allow-list
    $release = Read-Json "$PSScriptRoot\..\packs\starter\release.json"
    Assert ($release.url -ceq $WsPackUrl) 'release matches the project URL'
    foreach ($ok in $release.url, $release.url.Replace('github.com','GITHUB.COM'),
                    'https://objects.githubusercontent.com/a/b',
                    'https://release-assets.githubusercontent.com/a/b') {
        Assert (Test-WsPackUrl $ok) "should allow $ok"
    }
    foreach ($bad in 'http://github.com/o/r/x.zip', 'https://github.com.evil.net/x.zip', 'https://evilgithub.com/x.zip',
                     'https://github.com@evil.net/x.zip', 'https://user:pw@github.com/x.zip', 'https://github.com:8443/x.zip',
                     'ftp://github.com/x.zip', 'file:///C:/x.zip', 'https://example.com/x.zip', 'not a url', '',
                     'https://github.com/o/r/releases/download/starter-pack-v1/x.zip', "$WsPackUrl#notes",
                     'https://127.0.0.1/x.zip', 'https://github.com./o/r/x.zip',
                     'https://objects.githubusercontent.com.evil/x', 'https://release-assets.githubusercontent.com.evil/x',
                     "$WsPackUrl%2e%2e") {
        Assert (-not (Test-WsPackUrl $bad)) "should reject '$bad'"
    }

    # Entry names
    foreach ($ok in 'a.mp4', 'Night Sky.WEBM', 'credits.txt', 'pic.jpg') { Assert (Test-WsPackEntry $ok) "should allow entry $ok" }
    foreach ($bad in '..\evil.mp4', '../evil.mp4', 'a/..\b.mp4', 'C:\evil.mp4', 'c:evil.mp4', '\evil.mp4', '/evil.mp4', 'sub\a.mp4', 'sub/a.mp4',
                     'run.exe', 'x.scr', 'x.ps1', 'notes.txt', 'noextension', 'a..mp4', '', '..evil.mp4', 'a.mp4:x',
                     'CON.mp4', 'NUL.mp4', ('a' * 200 + '.mp4')) {
        Assert (-not (Test-WsPackEntry $bad)) "should reject entry '$bad'"
    }

    # A wrong hash (or size) deletes the .part file; a right one keeps it.
    $part = Join-Path $tmp 'p.part'
    [IO.File]::WriteAllBytes($part, [byte[]](1..50))
    $hash = (Get-FileHash -LiteralPath $part -Algorithm SHA256).Hash
    Assert (-not (Confirm-WsPackFile $part ('0' * 64) 50)) 'wrong hash was accepted'
    Assert (-not (Test-Path -LiteralPath $part)) 'wrong hash did not delete the .part file'
    [IO.File]::WriteAllBytes($part, [byte[]](1..50))
    Assert (-not (Confirm-WsPackFile $part $hash 49)) 'wrong size was accepted'
    Assert (-not (Test-Path -LiteralPath $part)) 'wrong size did not delete the .part file'
    [IO.File]::WriteAllBytes($part, [byte[]](1..50))
    Assert (Confirm-WsPackFile $part $hash 50) 'a correct file was rejected'
    Assert (Test-Path -LiteralPath $part) 'a correct file was deleted'

    # Extraction: only safe, allowed entries; an existing user file is never overwritten.
    [void][Reflection.Assembly]::Load('System.IO.Compression, Version=4.0.0.0, Culture=neutral, PublicKeyToken=b77a5c561934e089')
    [void][Reflection.Assembly]::Load('System.IO.Compression.FileSystem, Version=4.0.0.0, Culture=neutral, PublicKeyToken=b77a5c561934e089')
    $zipPath = Join-Path $tmp 'pack.zip'
    $zip = [IO.Compression.ZipFile]::Open($zipPath, 'Create')
    foreach ($name in 'good.mp4', 'credits.txt', 'mine.mp4') {
        $e = $zip.CreateEntry($name)
        $w = New-Object IO.StreamWriter($e.Open()); $w.Write('from zip'); $w.Dispose()
    }
    $zip.Dispose()
    $dest = Join-Path $tmp 'out\Starter pack'
    [void][IO.Directory]::CreateDirectory($dest)
    Set-Content -LiteralPath (Join-Path $dest 'mine.mp4') -Value 'user file'
    $done = Expand-WsPack $zipPath $dest
    Assert (($done.Keys | Sort-Object) -join ',' -eq 'credits.txt,good.mp4') "extracted the wrong entries: $($done.Keys -join ', ')"
    Assert ((Get-Content -LiteralPath (Join-Path $dest 'mine.mp4')) -eq 'user file') 'overwrote a user file'
    Assert ((Get-ChildItem -LiteralPath $dest).Count -eq 3) 'unexpected files in the destination'
    Assert (-not (Test-Path -LiteralPath (Join-Path $tmp 'out\escape.mp4')) -and -not (Test-Path -LiteralPath (Join-Path $tmp 'escape.mp4'))) 'a file escaped the destination'

    $zip = [IO.Compression.ZipFile]::Open($zipPath, 'Update')
    try { [void]$zip.CreateEntry('readme.txt') } finally { $zip.Dispose() }
    $other = Join-Path $tmp 'other'
    $rejected = $false
    try { Expand-WsPack $zipPath $other } catch { $rejected = $true }
    Assert ($rejected -and -not [IO.Directory]::Exists($other)) 'invalid pack is rejected as a whole'

    # Hostile archives: path traversal, absolute path, executable, too many entries — nothing left on disk.
    foreach ($hostile in @(
        @{ Name = 'traverse.zip'; Entries = @('..\evil.mp4') },
        @{ Name = 'abs.zip'; Entries = @('C:\evil.mp4') },
        @{ Name = 'exe.zip'; Entries = @('payload.exe') },
        @{ Name = 'subdir.zip'; Entries = @('sub\a.mp4') }
    )) {
        $hz = Join-Path $tmp $hostile.Name
        if (Test-Path -LiteralPath $hz) { Remove-Item -LiteralPath $hz -Force }
        $z = [IO.Compression.ZipFile]::Open($hz, 'Create')
        try {
            foreach ($entryName in $hostile.Entries) {
                $e = $z.CreateEntry($entryName)
                $w = $e.Open(); $b = [byte[]](1..8); $w.Write($b, 0, $b.Length); $w.Dispose()
            }
        } finally { $z.Dispose() }
        $hout = Join-Path $tmp ("out-" + $hostile.Name)
        $threw = $false
        try { Expand-WsPack $hz (Join-Path $hout 'Starter pack') } catch { $threw = $true }
        Assert ($threw -and -not [IO.Directory]::Exists($hout)) "hostile $($hostile.Name) leaves nothing"
    }
    $many = Join-Path $tmp 'many.zip'
    $z = [IO.Compression.ZipFile]::Open($many, 'Create')
    try {
        1..70 | ForEach-Object {
            $e = $z.CreateEntry("f$_.mp4")
            $w = $e.Open(); $b = [byte[]](1..4); $w.Write($b, 0, $b.Length); $w.Dispose()
        }
    } finally { $z.Dispose() }
    $manyOut = Join-Path $tmp 'many-out'
    $threw = $false
    try { Expand-WsPack $many (Join-Path $manyOut 'Starter pack') } catch { $threw = $true }
    Assert ($threw -and -not [IO.Directory]::Exists($manyOut)) 'entry-count limit leaves nothing'

    foreach ($length in 4,5,6) {
        $source = [IO.MemoryStream]::new([byte[]](1..$length))
        $sink = [IO.MemoryStream]::new()
        try {
            $copied = $false
            try { Copy-WsPackBytes $source $sink 5; $copied = $true } catch {}
            Assert ($copied -eq ($length -eq 5) -and $sink.Length -le 5) 'stream must have exactly the declared size'
        } finally { $source.Dispose(); $sink.Dispose() }
    }

    # Settings hides the download button when every file from pack.csv is already in Starter pack.
    $wallRoot = Join-Path $tmp 'ws-complete'
    Assert (-not (Test-StarterPackComplete $wallRoot)) 'an empty folder looked complete'
    $packDir = Join-Path $wallRoot 'Starter pack'
    [void][IO.Directory]::CreateDirectory($packDir)
    $manifest = Get-WsStarterPackManifestPath
    Assert (Test-Path -LiteralPath $manifest) 'pack.csv was not found'
    foreach ($row in Import-Csv -LiteralPath $manifest) {
        [IO.File]::WriteAllBytes((Join-Path $packDir $row.file), [byte[]](1))
    }
    Assert (-not (Test-StarterPackComplete $wallRoot)) 'missing credits.txt looked complete'
    Set-Content -LiteralPath (Join-Path $packDir 'credits.txt') -Value 'credits' -Encoding UTF8
    Assert (Test-StarterPackComplete $wallRoot) 'a full starter pack was not detected'
    Remove-Item -LiteralPath (Join-Path $packDir 'credits.txt') -Force
    Assert (-not (Test-StarterPackComplete $wallRoot)) 'after deleting credits.txt still looked complete'

    # Refuse a used output name before validating sources or changing the pack manifest.
    $existing = Join-Path $tmp 'existing.zip'
    [IO.File]::WriteAllText($existing, 'keep')
    $refused = $false
    try { & "$PSScriptRoot\..\tools\New-StarterPack.ps1" -MediaFolder $packDir -OutFile $existing 2>$null }
    catch { $refused = $_.Exception.Message -like 'Output already exists:*' }
    Assert ($refused -and [IO.File]::ReadAllText($existing) -ceq 'keep') 'pack tool refuses an existing output before reading media'

    # Negative controls prove the allow-lists are what reject bad input.
    function Test-WsPackEntry-Broken([string]$Name) {
        if (-not $Name -or $Name.Length -gt 128 -or $Name -ne $Name.Trim() -or
            $Name.IndexOfAny([IO.Path]::GetInvalidFileNameChars()) -ge 0) { return $false }
        $Name -eq 'credits.txt' -or $WsExtensions -contains [IO.Path]::GetExtension($Name)
    }
    Assert ((Test-WsPackEntry-Broken '..evil.mp4') -and -not (Test-WsPackEntry '..evil.mp4')) 'negative control: .. in entry name'
    function Test-WsPackUrl-Broken([string]$Url) {
        $u = $null
        [Uri]::TryCreate($Url, [UriKind]::Absolute, [ref]$u) -and $u.Scheme -eq 'https'
    }
    Assert ((Test-WsPackUrl-Broken 'https://evil.example/pack.zip') -and -not (Test-WsPackUrl 'https://evil.example/pack.zip')) 'negative control: URL host allow-list'
} finally { Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue }
