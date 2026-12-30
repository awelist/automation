param(
    [string]$BaseDir = "",
    [switch]$WhatIf
)

if ([string]::IsNullOrWhiteSpace($BaseDir)) {
    Write-Error "Please provide -BaseDir pointing to the awelist org directory."
    exit 1
}

$SupportBadgePattern = [regex]::new(
    '\[\!\[Support Open Work\]\(https://img\.shields\.io/badge/Support-Open%20Work-0A0A0A\?style=flat&logo=github\)\]\(https://github\.com/(?:brandonhimpfen|awelist)/support\) ?'
)
$Utf8NoBom = New-Object System.Text.UTF8Encoding($false)
$updatedCount = 0

Get-ChildItem -Path $BaseDir -Directory | ForEach-Object {
    $mdsPath = Join-Path $_.FullName "src\README.mds"
    if (-not (Test-Path -LiteralPath $mdsPath)) { return }

    $original = [System.IO.File]::ReadAllText($mdsPath, [System.Text.Encoding]::UTF8)
    $content = $SupportBadgePattern.Replace($original, '')
    $content = $content.Replace('https://github.com/brandonhimpfen', 'https://github.com/awelist')
    $content = [regex]::Replace($content, '(?<=\S) {2,}(?=\[!\[)', ' ')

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
