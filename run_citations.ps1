param(
    [switch]$Check,
    [string]$Date = ""
)

$BaseDir = ""
$Script = Join-Path $BaseDir "generate_citation.py"

if (-not (Test-Path $Script)) {
    Write-Error "generate_citation.py not found at $Script"
    exit 1
}

Get-ChildItem -Path $BaseDir -Directory | ForEach-Object {
    if ($_.Name -eq "awesome-lists-template") { return }
    if (-not (Test-Path (Join-Path $_.FullName ".git"))) { return }

    $argsList = @($Script, "--repo", $_.FullName)
    if ($Check) { $argsList += "--check" }
    if ($Date -ne "") { $argsList += @("--date", $Date) }

    python @argsList
}
