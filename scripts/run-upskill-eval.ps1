<#
.SYNOPSIS
  Run `upskill eval` against a skill, with ANTHROPIC_API_KEY injected from the
  DPAPI secret store. Wraps `Invoke-WithSecrets.ps1` so the API key never
  appears in plaintext env vars or process args.

.DESCRIPTION
  Required: add `ANTHROPIC_API_KEY` to the DPAPI store first:
      & "$env:USERPROFILE\.claude\secrets\Set-Secret.ps1" -Name ANTHROPIC_API_KEY

  upskill bills against your Anthropic API account (NOT your Claude Code
  subscription). Each eval run is ~5-30k tokens against the eval model;
  pass `-Models haiku` to stay cheap.

.PARAMETER SkillPath
  Path to the skill directory containing SKILL.md. Required.

.PARAMETER Tests
  Path to tests.json. If omitted, upskill auto-generates tests (extra API cost).
  Convention: place `tests.json` alongside SKILL.md and let this script find it.

.PARAMETER Models
  Model name(s) to eval against. Default: haiku. Repeatable.

.PARAMETER Runs
  Number of runs per model for variance. Default: 1.

.PARAMETER Verbose
  Pass -v to upskill (per-test detail).

.EXAMPLE
  # Eval /handoff skill with Haiku, using the bundled tests.json:
  .\run-upskill-eval.ps1 -SkillPath ~\.claude\skills\handoff

.EXAMPLE
  # Compare Haiku vs Sonnet on /self-improving-loop, 3 runs each:
  .\run-upskill-eval.ps1 -SkillPath ~\.claude\skills\self-improving-loop -Models haiku,sonnet -Runs 3
#>
param(
  [Parameter(Mandatory=$true)][string]$SkillPath,
  [string]$Tests = '',
  [string[]]$Models = @('haiku'),
  [int]$Runs = 1,
  [switch]$VerboseOutput
)

$ErrorActionPreference = 'Stop'

# Resolve skill path
if (-not (Test-Path $SkillPath)) { throw "skill path not found: $SkillPath" }
$skillDir = (Get-Item $SkillPath).FullName

# Auto-detect tests.json if not specified
if (-not $Tests) {
  $autoTests = Join-Path $skillDir 'tests.json'
  if (Test-Path $autoTests) { $Tests = $autoTests }
}

# Build upskill args
$upskillArgs = @('eval', $skillDir)
foreach ($m in $Models) { $upskillArgs += @('-m', $m) }
if ($Runs -gt 1) { $upskillArgs += @('--runs', $Runs) }
if ($Tests) { $upskillArgs += @('--tests', $Tests) }
if ($VerboseOutput) { $upskillArgs += '-v' }

Write-Host "[upskill] skill: $skillDir"
Write-Host "[upskill] tests: $(if ($Tests) { $Tests } else { '(auto-generate)' })"
Write-Host "[upskill] models: $($Models -join ', ')"
Write-Host "[upskill] runs: $Runs"
Write-Host ""

# Run upskill through Invoke-WithSecrets so ANTHROPIC_API_KEY stays out of plaintext
$invokeWithSecrets = "$env:USERPROFILE\.claude\secrets\Invoke-WithSecrets.ps1"
if (-not (Test-Path $invokeWithSecrets)) {
  throw "Invoke-WithSecrets.ps1 not found at $invokeWithSecrets. See ../patterns/dpapi-secret-roundtrip.md for the secret-store pattern."
}

& $invokeWithSecrets `
  -Secrets ANTHROPIC_API_KEY `
  -Command 'upskill' `
  @upskillArgs

exit $LASTEXITCODE
