param(
    [string]$BaseDir = "",
    [switch]$WhatIf
)

if ([string]::IsNullOrWhiteSpace($BaseDir)) {
    Write-Error "Please provide -BaseDir pointing to the awelist org directory."
    exit 1
}

$Utf8NoBom = New-Object System.Text.UTF8Encoding($false)
$EmDash = [string]([char]0x2014)
$updatedCount = 0

$UnboldLinkPattern = [regex]::new('(?m)^([ \t]*\|[ \t]*[-*][ \t]+)\*\*(\[[^\]]+\]\([^)]+\))\*\*')
$DashAfterLinkPattern = [regex]::new('(?m)^([ \t]*\|[ \t]*[-*][ \t]+\[[^\]]+\]\([^)]+\)[ \t]+)[\u2013-]([ \t]+)')

Get-ChildItem -Path $BaseDir -Directory | ForEach-Object {
    $mdsPath = Join-Path $_.FullName "src\README.mds"
    if (-not (Test-Path -LiteralPath $mdsPath)) { return }

    $original = [System.IO.File]::ReadAllText($mdsPath, [System.Text.Encoding]::UTF8)
    $content = $UnboldLinkPattern.Replace($original, '$1$2')
    $content = $DashAfterLinkPattern.Replace($content, "`$1$EmDash`$2")

    if ($content -ne $original) {
        $updatedCount++
        if ($WhatIf) {
            Write-Host "[DRY-RUN] $($_.Name)\src\README.mds" -ForegroundColor Yellow
        } else {
            [System.IO.File]::WriteAllText($mdsPath, $content, $Utf8NoBom)
            Write-Host "[UPDATED] $($_.Name)\src\README.mds" -ForegroundColor Green
        }
    }
}

Write-Host "Done. Files changed: $updatedCount" -ForegroundColor Cyan
