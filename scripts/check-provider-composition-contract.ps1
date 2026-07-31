param(
  [Parameter(Mandatory = $true)]
  [string]$ManifestPath,
  [switch]$RequireNoLiveExecution,
  [switch]$RequireEvidenceSlots,
  [switch]$RequireBothProviders
)

$ErrorActionPreference = 'Stop'

if (-not (Test-Path -LiteralPath $ManifestPath)) {
  throw "provider composition contract not found: $ManifestPath"
}
$manifest = Get-Content -Raw -LiteralPath $ManifestPath | ConvertFrom-Json
$passes = "$($manifest.schema)" -eq 'isochronon.provider-composition-contract.v1' -and
  "$($manifest.status)" -eq 'provider-composition-ready' -and
  "$($manifest.manifest_digest)" -match '^[0-9a-f]{64}$' -and
  [int]$manifest.command_exit_code -eq 0
if ($RequireNoLiveExecution) {
  $passes = $passes -and
    -not [bool]$manifest.executes_live_io -and
    -not [bool]$manifest.may_open_device_now
}
if ($RequireEvidenceSlots) {
  $passes = $passes -and
    [int]$manifest.capability_count -eq
      ([int]$manifest.runner_count + [int]$manifest.commissioning_action_count) -and
    [int]$manifest.evidence_slot_count -eq
      [int]$manifest.capability_count
}
if ($RequireBothProviders) {
  $passes = $passes -and [int]$manifest.provider_count -ge 2
}

Write-Output "provider_composition_contract_check=$(if ($passes) { 'PASS' } else { 'FAIL' })"
Write-Output "manifest_digest=$($manifest.manifest_digest)"
Write-Output "provider_count=$($manifest.provider_count)"
Write-Output "executes_live_io=$($manifest.executes_live_io.ToString().ToLowerInvariant())"
if (-not $passes) {
  exit 1
}
