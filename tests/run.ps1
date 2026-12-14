# Runs every tests\*.Check.ps1. A check fails by throwing. Exits 1 if any check failed.

function Assert($Condition, [string]$Message) { if (-not $Condition) { throw "Assertion failed: $Message" } }

$failed = 0
foreach ($check in Get-ChildItem -LiteralPath $PSScriptRoot -Filter '*.Check.ps1') {
    try {
        & $check.FullName
        Write-Host "PASS  $($check.Name)"
    } catch {
        Write-Host "FAIL  $($check.Name): $($_.Exception.Message)"
        $failed++
    }
}
exit [int]($failed -gt 0)
