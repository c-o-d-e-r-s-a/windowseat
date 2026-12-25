# Builds the website, then checks its files, links and the download address. Nothing is fetched.
$root = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..'))
$out = Join-Path $root 'dist\site'
$siteUrl = 'https://c-o-d-e-r-s-a.github.io/windowseat/'
$storeUrl = 'https://apps.microsoft.com/detail/9PMVWT0T163J'

& (Join-Path $root 'tools\Build-Site.ps1') 6>$null

$html = [IO.File]::ReadAllText((Join-Path $out 'index.html'))
$html = [regex]::Replace($html, '(?s)<!--.*?-->', '')
$css = [IO.File]::ReadAllText((Join-Path $out 'style.css'))
$js = [IO.File]::ReadAllText((Join-Path $out 'site.js'))

function Assert-SiteFile([string]$Reference) {
    Assert ($Reference -notmatch '^([a-z][a-z0-9+.-]*:|/)') "'$Reference' must be a relative path (the site lives under /windowseat/)"
    # Exact spelling, because GitHub Pages is case-sensitive and Windows is not.
    $name = Split-Path $Reference -Leaf
    $folder = Join-Path $out (Split-Path $Reference -Parent)
    Assert ((Test-Path -LiteralPath $folder) -and (@(Get-ChildItem -LiteralPath $folder -File).Name -ccontains $name)) "missing file: $Reference"
}

$ids = @([regex]::Matches($html, '\sid="([^"]+)"') | ForEach-Object { $_.Groups[1].Value })
Assert ($ids.Count -eq @($ids | Select-Object -Unique).Count) 'every id is used once'

$links = @()
$files = 0
foreach ($tag in [regex]::Matches($html, '<([a-zA-Z]+)\b[^>]*>')) {
    foreach ($attribute in [regex]::Matches($tag.Value, '\s(href|src|srcset|poster|data|action|xlink:href)="([^"]*)"')) {
        $value = $attribute.Groups[2].Value
        if ($value.StartsWith('#')) {
            Assert ($ids -ccontains $value.Substring(1)) "nothing on the page has the id $value"
        } elseif ($tag.Groups[1].Value -eq 'a' -and $value -match '^https://') {
            $links += $value
            Assert ($tag.Value -match '\btarget="_blank"') "external link opens in a new tab: $value"
            Assert ($tag.Value -match '\brel="noopener noreferrer"') "external link uses noopener: $value"
        } else {
            Assert-SiteFile $value
            $files++
        }
    }
}
Assert ($files -ge 5) 'the page uses its style sheet, script and images'

# Link previews need full addresses, so these are the only ones outside <a>.
$preview = [regex]::Match($html, '<meta property="og:image" content="([^"]+)"').Groups[1].Value
Assert ($preview.StartsWith($siteUrl)) 'og:image is on this site'
Assert-SiteFile $preview.Substring($siteUrl.Length)

foreach ($match in [regex]::Matches($html, 'url\(([^)]*)\)')) {
    Assert ($match.Groups[1].Value.StartsWith('#')) "drawings use only shapes from this page: $($match.Value)"
    Assert ($ids -ccontains $match.Groups[1].Value.Substring(1)) "missing shape: $($match.Value)"
}
Assert ($css -notmatch '@import|url\(|//') 'the style sheet loads nothing'
Assert ($js -notmatch 'https?:|//[a-z0-9-]+\.|fetch\(|XMLHttpRequest|WebSocket|sendBeacon|import\(|\.src\b|cookie|localStorage') 'the script loads and stores nothing'

$mainButton = [regex]::Match($html, '<a class="download" href="([^"]+)"').Groups[1].Value
Assert ($mainButton -ceq $storeUrl) "the first button opens the Microsoft Store page: $mainButton"
Assert (-not @($links | Where-Object { $_ -match '\.exe$' }).Count) 'the page does not offer a setup file download'
Assert (($html -replace '<[^>]+>', ' ') -notmatch '\bv?\d+\.\d+\.\d+\b') 'no version number is written on the page'

# Every guide linked from the page exists in this repo, and every guide is linked.
$guides = @($links | ForEach-Object { if ($_ -match '/blob/main/(docs/README\..+\.md)$') { Split-Path $Matches[1] -Leaf } })
$docs = @(Get-ChildItem -LiteralPath (Join-Path $root 'docs') -Filter 'README.*.md' | ForEach-Object { $_.Name })
Assert (-not (Compare-Object $guides $docs -CaseSensitive)) 'the page links every translated guide'

foreach ($unwanted in 'app-about', 'app-lively-missing') { Assert (-not $html.Contains($unwanted)) "$unwanted.png is not used" }
$media = @(Get-ChildItem -LiteralPath $out -Recurse -File | Where-Object { $_.Extension -notin '.html', '.css', '.js', '.png', '.jpg', '.ico' })
Assert ($media.Count -eq 0) "unexpected files in the site: $($media.Name -join ', ')"
