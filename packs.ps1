# PowerShell wrapper: runs the pack scripts through Git Bash.
#   .\packs.ps1 build c        .\packs.ps1 smoke all       .\packs.ps1 bundle r
#   .\packs.ps1 run-all all    .\packs.ps1 measure          .\packs.ps1 leaks
param(
    [Parameter(Mandatory = $true, Position = 0)]
    [ValidateSet("build", "smoke", "bundle", "run-all", "measure", "leaks", "secrets-scan")]
    [string]$Command,
    [Parameter(Position = 1, ValueFromRemainingArguments = $true)]
    [string[]]$Packs
)
$ErrorActionPreference = "Stop"
$bash = @(
    "$env:ProgramFiles\Git\bin\bash.exe",
    "${env:ProgramFiles(x86)}\Git\bin\bash.exe",
    "$env:LOCALAPPDATA\Programs\Git\bin\bash.exe"
) | Where-Object { Test-Path $_ } | Select-Object -First 1
if (-not $bash) { throw "Git Bash not found. Install Git for Windows." }
Set-Location $PSScriptRoot
$env:CHERE_INVOKING = "1"
$env:DWPACK_ARGS = ($Packs -join " ")
& $bash -lc "bash scripts/$Command.sh `$DWPACK_ARGS"
exit $LASTEXITCODE
