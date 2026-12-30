param(
    [string]$BaseDir = "",
    [string]$Message = "",
    [switch]$WhatIf,
    [switch]$NoPush
)

$ErrorActionPreference = "Continue"
$RepoRoot = Split-Path -Parent $PSScriptRoot
$ConfigPath = Join-Path $RepoRoot "config.json"

if (-not (Test-Path -LiteralPath $ConfigPath)) {
    Write-Error "Missing config.json at $ConfigPath"
    exit 1
}

$Config = Get-Content -LiteralPath $ConfigPath -Raw | ConvertFrom-Json

if ([string]::IsNullOrWhiteSpace($BaseDir)) { $BaseDir = $Config.base_dir }
if ([string]::IsNullOrWhiteSpace($BaseDir)) {
    Write-Error "Please provide -BaseDir or set base_dir in config.json."
    exit 1
}
if ([string]::IsNullOrWhiteSpace($Message)) { $Message = $Config.default_commit_message }

$Excludes = [System.Collections.Generic.HashSet[string]]::new([string[]]$Config.exclude_repos, [System.StringComparer]::OrdinalIgnoreCase)
$Mdsc = $Config.mdsc_command
$SrcRel = $Config.source_file
$OutRel = $Config.output_file

$ok = 0; $skipped = 0; $failed = 0

Get-ChildItem -Path $BaseDir -Directory | ForEach-Object {
    $name = $_.Name
    if ($Excludes.Contains($name)) { $skipped++; return }

    $gitDir = Join-Path $_.FullName ".git"
    $srcPath = Join-Path $_.FullName $SrcRel
    $outPath = Join-Path $_.FullName $OutRel

    if (-not (Test-Path -LiteralPath $gitDir) -or -not (Test-Path -LiteralPath $srcPath)) {
        $skipped++; return
    }

    if ($WhatIf) {
        Write-Host "[DRY-RUN] $name : $Mdsc build --check $srcPath" -ForegroundColor Yellow
        $ok++; return
    }

    & $Mdsc build --check $srcPath
    if ($LASTEXITCODE -ne 0) {
        Write-Host "[FAIL-CHECK] $name" -ForegroundColor Red
        $failed++; return
    }

    & $Mdsc build -o $outPath $srcPath
    if ($LASTEXITCODE -ne 0) {
        Write-Host "[FAIL-BUILD] $name" -ForegroundColor Red
        $failed++; return
    }

    git -C $_.FullName add $OutRel $SrcRel
    git -C $_.FullName diff --cached --quiet
    if ($LASTEXITCODE -eq 0) {
        Write-Host "[UNCHANGED] $name" -ForegroundColor DarkGray
        $skipped++; return
    }

    git -C $_.FullName commit -m $Message
    if (-not $NoPush) {
        git -C $_.FullName push
        if ($LASTEXITCODE -ne 0) {
            Write-Host "[FAIL-PUSH] $name" -ForegroundColor Red
            $failed++; return
        }
    }

    Write-Host "[OK] $name" -ForegroundColor Green
    $ok++
}

Write-Host "Done. OK: $ok | Skipped: $skipped | Failed: $failed" -ForegroundColor Cyan
