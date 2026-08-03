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
$passes = "$($manifest.schema)" -eq 'isochronon.provider-composition-contract.v2' -and
  "$($manifest.status)" -eq 'provider-composition-ready' -and
  "$($manifest.manifest_digest)" -match '^[0-9a-f]{64}$' -and
  "$($manifest.moonecat_identity_composition_digest)" -match '^[0-9a-f]{64}$' -and
  "$($manifest.moonecat_provider_manifest_digest)" -match '^[0-9a-f]{64}$' -and
  "$($manifest.moonecat_selected_profile_digest)" -match '^[0-9a-f]{64}$' -and
  [int]$manifest.command_exit_code -eq 0
if ($RequireNoLiveExecution) {
  $passes = $passes -and
    -not [bool]$manifest.executes_live_io -and
    -not [bool]$manifest.may_open_device_now
}
if ($RequireEvidenceSlots) {
  $passes = $passes -and
    [int]$manifest.capability_count -eq
      ([int]$manifest.runner_count + [int]$manifest.provider_operation_count) -and
    [int]$manifest.evidence_slot_count -eq
      [int]$manifest.capability_count
}
if ($RequireBothProviders) {
  $passes = $passes -and [int]$manifest.provider_count -ge 2
}

Write-Output "provider_composition_contract_check=$(if ($passes) { 'PASS' } else { 'FAIL' })"
Write-Output "manifest_digest=$($manifest.manifest_digest)"
Write-Output "moonecat_identity_composition_digest=$($manifest.moonecat_identity_composition_digest)"
Write-Output "moonecat_provider_manifest_digest=$($manifest.moonecat_provider_manifest_digest)"
Write-Output "moonecat_selected_profile_digest=$($manifest.moonecat_selected_profile_digest)"
Write-Output "provider_count=$($manifest.provider_count)"
Write-Output "executes_live_io=$($manifest.executes_live_io.ToString().ToLowerInvariant())"
if (-not $passes) {
  exit 1
}
