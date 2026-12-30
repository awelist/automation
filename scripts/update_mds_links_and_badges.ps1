param(
    [string]$BaseDir = "",
    [switch]$WhatIf
)

if ([string]::IsNullOrWhiteSpace($BaseDir)) {
    Write-Error "Please provide -BaseDir pointing to the awelist org directory."
    exit 1
}

$Utf8NoBom = New-Object System.Text.UTF8Encoding($false)
$updatedCount = 0

$Replacements = @(
    @{
        Old = '[![Awesome Lists](https://srv-cdn.himpfen.io/badges/awesome-lists/awesomelists-flat.svg)](https://github.com/awelist/awesome-lists)'
        New = '[![Awesome Lists](https://srv-cdn.himpfen.io/badges/awesome-lists/awesomelists-flat.svg)](https://github.com/awelist/awesome)'
    },
    @{
        Old = '[![GitHub Sponsor](https://srv-cdn.himpfen.io/badges/github/github-flat.svg)](https://github.com/sponsors/brandonhimpfen)'
        New = '[![GitHub Sponsor](https://srv-cdn.himpfen.io/badges/github/github-flat.svg)](https://github.com/sponsors/awelist)'
    },
    @{
        Old = '[![Buy Me a Coffee](https://srv-cdn.himpfen.io/badges/buymeacoffee/buymeacoffee-flat.svg)](https://buymeacoffee.com/brandonhimpfen)'
        New = '[![Buy Me a Coffee](https://srv-cdn.himpfen.io/badges/buymeacoffee/buymeacoffee-flat.svg)](https://buymeacoffee.com/awesomelists)'
    },
    @{
        Old = '[![Ko-Fi](https://srv-cdn.himpfen.io/badges/kofi/kofi-flat.svg)](https://ko-fi.com/brandonhimpfen)'
        New = '[![Ko-Fi](https://srv-cdn.himpfen.io/badges/kofi/kofi-flat.svg)](https://ko-fi.com/awesomelists)'
    },
    @{
        Old = '[![X](https://srv-cdn.himpfen.io/badges/twitter/twitter-flat.svg)](https://x.com/ListsAwesome)'
        New = '[![X](https://srv-cdn.himpfen.io/badges/twitter/twitter-flat.svg)](https://x.com/awelist)'
    },
    @{
        Old = 'https://github.com/sponsors/brandonhimpfen'
        New = 'https://github.com/sponsors/awelist'
    }
)

Get-ChildItem -Path $BaseDir -Directory | ForEach-Object {
    $mdsPath = Join-Path $_.FullName "src\README.mds"
    if (-not (Test-Path -LiteralPath $mdsPath)) { return }

    $original = [System.IO.File]::ReadAllText($mdsPath, [System.Text.Encoding]::UTF8)
    $content = $original
    foreach ($r in $Replacements) {
        $content = $content.Replace($r.Old, $r.New)
    }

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
