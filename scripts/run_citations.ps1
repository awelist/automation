param(
    [string]$BaseDir = ""
)

if ([string]::IsNullOrWhiteSpace($BaseDir)) {
    Write-Error "Please provide -BaseDir pointing to the awelist org directory."
    exit 1
}

$Script = Join-Path $PSScriptRoot "generate_citation.py"
py -3 $Script $BaseDir
