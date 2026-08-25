#Requires -Version 5.1
<#
.SYNOPSIS
  Prerequisites check + AoC single-agent regression eval.

.PARAMETER Config
  Runtime config. Defaults to agent-config.local.yaml when present, otherwise
  profiles/aoc-solver/agent-config.example.yaml.

.PARAMETER TaskId
  Optional task filter. When omitted, runs the full local bank.

.PARAMETER AgentBin
  Optional path to kbshff (otherwise resolve-kbshff.ps1).
#>
param(
    [string]$Config = "",
    [string[]]$TaskId = @(),
    [string]$AgentBin = ""
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$RepoRoot = Resolve-Path (Join-Path $PSScriptRoot "..")
Set-Location $RepoRoot

. (Join-Path $PSScriptRoot "import-dotenv.ps1")
Import-DotEnv (Join-Path $RepoRoot ".env")

$bankDir = Join-Path $RepoRoot "aoc-bank"
if (-not (Test-Path -LiteralPath $bankDir -PathType Container)) {
    throw @"
AoC regression bank not found: $bankDir

Copy the example and fill real tasks (gitignored):
  Copy-Item -Recurse .\bank.example .\aoc-bank
"@
}

$taskCount = @(Get-ChildItem -LiteralPath $bankDir -Filter "*.json").Count
if ($taskCount -eq 0) {
    throw "AoC regression bank is empty: $bankDir"
}

if (-not $Config) {
    $localConfig = Join-Path $RepoRoot "agent-config.local.yaml"
    $exampleConfig = Join-Path $RepoRoot "profiles\aoc-solver\agent-config.example.yaml"
    if (Test-Path -LiteralPath $localConfig -PathType Leaf) {
        $Config = $localConfig
    } else {
        $Config = $exampleConfig
    }
}

if (-not (Test-Path -LiteralPath $Config -PathType Leaf)) {
    throw "AoC regression config not found: $Config"
}

$configText = Get-Content -LiteralPath $Config -Raw -Encoding UTF8
if (-not (Test-ProviderApiKeyAvailable $configText)) {
    $apiKeyEnv = "OPENAI_API_KEY"
    $match = [regex]::Match($configText, '(?m)^\s*api_key_env:\s*"([^"]+)"')
    if (-not $match.Success) {
        $match = [regex]::Match($configText, "(?m)^\s*api_key_env:\s*'([^']+)'")
    }
    if (-not $match.Success) {
        $match = [regex]::Match($configText, '(?m)^\s*api_key_env:\s*([A-Za-z_][A-Za-z0-9_]*)')
    }
    if ($match.Success) {
        $apiKeyEnv = $match.Groups[1].Value.Trim()
    }

    throw @"
AoC regression requires a provider API key via environment.

Set:
  - environment variable $apiKeyEnv
  - $apiKeyEnv in $(Join-Path $RepoRoot '.env')

Inline provider.api_key in config is rejected by ConfigSafetyValidator.
"@
}
if (-not (Get-Command node -ErrorAction SilentlyContinue)) {
    throw "AoC regression requires Node.js on PATH (aoc-live/mcp-aoc-tasks.js)."
}
if (-not (Get-Command python -ErrorAction SilentlyContinue)) {
    throw "AoC regression requires python on PATH (home.run solutions)."
}

$resolveExit = 0
try {
    $resolvedBin = & (Join-Path $PSScriptRoot "resolve-kbshff.ps1") -AgentBin $AgentBin
    if (Test-Path variable:/LASTEXITCODE) { $resolveExit = [int]$LASTEXITCODE }
} catch {
    throw "Failed to resolve kbshff binary: $($_.Exception.Message)"
}
if ($resolveExit -ne 0 -or [string]::IsNullOrWhiteSpace(($resolvedBin | Out-String).Trim())) {
    throw "Failed to resolve kbshff binary"
}
$resolvedBin = ($resolvedBin | Select-Object -Last 1).ToString().Trim()

Write-Host "AoC regression: bank=$bankDir tasks=$taskCount config=$Config"
Write-Host "Using kbshff: $resolvedBin"

$evalArgs = @{
    Config   = $Config
    BankDir  = $bankDir
    AgentBin = $resolvedBin
}
if ($TaskId.Count -gt 0) {
    $evalArgs.TaskId = $TaskId
}

& (Join-Path $PSScriptRoot "aoc-eval.ps1") @evalArgs
if ($LASTEXITCODE -ne 0) {
    exit $LASTEXITCODE
}

Write-Host "AoC regression passed."
