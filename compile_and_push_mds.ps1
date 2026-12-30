param(
    [switch]$WhatIf,
    [switch]$NoPush,
    [string]$Message = "chore: compile src/README.mds to README.md"
)

$BaseDir = ""

$ExcludeFolders = @(
    "awesome-lists-template",
    "awesome-lists-badges",
    "awesome"
)

$mdscCmd = Get-Command mdsc -ErrorAction SilentlyContinue
if (-not $mdscCmd) {
    Write-Error "mdsc was not found on PATH. Add mdsc to PATH before running."
    exit 1
}

if (-not (Test-Path $BaseDir)) {
    Write-Error "Base directory not found: $BaseDir"
    exit 1
}

$compiledCount = 0
$pushedCount   = 0
$failedRepos   = @()

Get-ChildItem -Path $BaseDir -Directory | ForEach-Object {
    $repoName = $_.Name
    $repoPath = $_.FullName

    if ($ExcludeFolders -contains $repoName) {
        return
    }

    if (-not (Test-Path (Join-Path $repoPath ".git"))) {
        return
    }

    $mdsPath    = Join-Path $repoPath "src\README.mds"
    $readmePath = Join-Path $repoPath "README.md"

    if (-not (Test-Path $mdsPath)) {
        return
    }

    # Check if src/README.mds or README.md has uncommitted changes, or if README.md is behind src/README.mds
    $status = (git -C $repoPath status --porcelain 2>$null)
    $mdsTime = (Get-Item $mdsPath).LastWriteTimeUtc
    $readmeNeedsCompile = $false

    if (-not (Test-Path $readmePath)) {
        $readmeNeedsCompile = $true
    } else {
        $readmeTime = (Get-Item $readmePath).LastWriteTimeUtc
        if ($mdsTime -gt $readmeTime) {
            $readmeNeedsCompile = $true
        }
    }

    if ($status -match 'src/README\.mds|src\\README\.mds') {
        $readmeNeedsCompile = $true
    }

    if (-not $readmeNeedsCompile -and -not $status) {
        return
    }

    Write-Host "[REPO] $repoName" -ForegroundColor Cyan

    if ($readmeNeedsCompile) {
        if ($WhatIf) {
            Write-Host "  [DRY-RUN] Would compile: mdsc build -o README.md src/README.mds" -ForegroundColor Yellow
        } else {
            & mdsc build -o $readmePath $mdsPath
            if ($LASTEXITCODE -ne 0) {
                Write-Host "  [FAIL] mdsc failed in $repoName" -ForegroundColor Red
                $failedRepos += $repoName
                return
            }
            $compiledCount++
            Write-Host "  [COMPILED] src\README.mds -> README.md" -ForegroundColor Green
        }
    }

    if ($WhatIf) {
        $dirty = git -C $repoPath status --porcelain
        if ($dirty -or $readmeNeedsCompile) {
            Write-Host "  [DRY-RUN] Would stage, commit, and push changes" -ForegroundColor Yellow
        }
        return
    }

    $dirtyNow = git -C $repoPath status --porcelain
    if (-not $dirtyNow) {
        Write-Host "  [SKIP] No changes to commit" -ForegroundColor DarkGray
        return
    }

    git -C $repoPath add -A
    git -C $repoPath commit -m $Message | Out-Null
    if ($LASTEXITCODE -ne 0) {
        Write-Host "  [FAIL] git commit failed in $repoName" -ForegroundColor Red
        $failedRepos += $repoName
        return
    }

    if (-not $NoPush) {
        git -C $repoPath push
        if ($LASTEXITCODE -ne 0) {
            Write-Host "  [FAIL] git push failed in $repoName" -ForegroundColor Red
            $failedRepos += $repoName
            return
        }
        $pushedCount++
        Write-Host "  [PUSHED] Committed and pushed $repoName" -ForegroundColor Green
    } else {
        Write-Host "  [COMMITTED] (-NoPush set)" -ForegroundColor Yellow
    }
}

Write-Host ""
Write-Host "Summary: compiled=$compiledCount, pushed=$pushedCount, failed=$($failedRepos.Count)" -ForegroundColor Cyan
if ($failedRepos.Count -gt 0) {
    Write-Host "Failed repos: $($failedRepos -join ', ')" -ForegroundColor Red
    exit 1
}
