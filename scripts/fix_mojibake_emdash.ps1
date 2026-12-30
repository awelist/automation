param(
    [string]$BaseDir = "",
    [switch]$WhatIf
)

if ([string]::IsNullOrWhiteSpace($BaseDir)) {
    Write-Error "Please provide -BaseDir pointing to the awelist org directory."
    exit 1
}

$Utf8NoBom = New-Object System.Text.UTF8Encoding($false)
$BadEmDash = [string]([char]0x00E2) + [char]0x20AC + [char]0x201D
$RealEmDash = [string]([char]0x2014)
$updatedCount = 0

Get-ChildItem -Path $BaseDir -Directory | ForEach-Object {
    $mdsPath = Join-Path $_.FullName "src\README.mds"
    if (-not (Test-Path -LiteralPath $mdsPath)) { return }

    $original = [System.IO.File]::ReadAllText($mdsPath, [System.Text.Encoding]::UTF8)
    if ($original.Contains($BadEmDash)) {
        $content = $original.Replace($BadEmDash, $RealEmDash)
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
