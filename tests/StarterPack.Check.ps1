# Starter pack safety: URL allow-list, hash check, and zip extraction. No network; all files live under %TEMP%.
. "$PSScriptRoot\..\src\Get-StarterPack.ps1"

$tmp = Join-Path ([IO.Path]::GetTempPath()) "ws-pack-check-$([guid]::NewGuid().ToString('N'))"
[void][IO.Directory]::CreateDirectory($tmp)
$WsLogPath = Join-Path $tmp 'test.log'   # keep the real log clean
try {
    # URL allow-list
    foreach ($ok in 'https://github.com/o/r/releases/download/starter-pack-v1/x.zip',
                    'https://objects.githubusercontent.com/a/b',
                    'https://release-assets.githubusercontent.com/a/b') {
        Assert (Test-WsPackUrl $ok) "should allow $ok"
    }
    foreach ($bad in 'http://github.com/o/r/x.zip', 'https://github.com.evil.net/x.zip', 'https://evilgithub.com/x.zip',
                     'https://github.com@evil.net/x.zip', 'https://user:pw@github.com/x.zip', 'https://github.com:8443/x.zip',
                     'ftp://github.com/x.zip', 'file:///C:/x.zip', 'https://example.com/x.zip', 'not a url', '') {
        Assert (-not (Test-WsPackUrl $bad)) "should reject '$bad'"
    }

    # Entry names
    foreach ($ok in 'a.mp4', 'Night Sky.WEBM', 'credits.txt', 'pic.jpg') { Assert (Test-WsPackEntry $ok) "should allow entry $ok" }
    foreach ($bad in '..\evil.mp4', '../evil.mp4', 'a/..\b.mp4', 'C:\evil.mp4', 'c:evil.mp4', '\evil.mp4', '/evil.mp4', 'sub\a.mp4', 'sub/a.mp4',
                     'run.exe', 'x.scr', 'x.ps1', 'notes.txt', 'noextension', 'a..mp4', '') {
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
    Add-Type -AssemblyName System.IO.Compression, System.IO.Compression.FileSystem
    $zipPath = Join-Path $tmp 'pack.zip'
    $zip = [IO.Compression.ZipFile]::Open($zipPath, 'Create')
    foreach ($name in 'good.mp4', 'credits.txt', 'mine.mp4', '..\escape.mp4', '../escape2.mp4', 'C:\abs.mp4', 'sub\deep.mp4', 'malware.exe', 'readme.txt') {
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
} finally { Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue }
