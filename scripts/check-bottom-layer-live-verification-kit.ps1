param(
  [Parameter(Mandatory = $true)]
  [string]$KitPath,

  [string]$RootDir = '',
  [switch]$RequireNoLiveExecution,
  [switch]$RequireMultitargetSuite,
  [switch]$RequireProviderManifest,
  [switch]$RequireBlockedLiveEvidence
)

$ErrorActionPreference = 'Stop'
$script:Errors = @()

function Add-BottomLayerKitCheckError([string]$Message) {
  $script:Errors += $Message
}

function Resolve-BottomLayerKitCheckPath([string]$Path, [string]$BaseDir) {
  if ([string]::IsNullOrWhiteSpace($Path)) {
    return ''
  }
  if ([System.IO.Path]::IsPathRooted($Path)) {
    return $Path
  }
  return Join-Path $BaseDir $Path
}

function Get-BottomLayerKitCheckSha256Bytes([byte[]]$Bytes) {
  $sha = [System.Security.Cryptography.SHA256]::Create()
  try {
    $digest = $sha.ComputeHash($Bytes)
    return (($digest | ForEach-Object { $_.ToString('x2') }) -join '')
  } finally {
    $sha.Dispose()
  }
}

function Get-BottomLayerKitCheckStringHash([string]$Text) {
  return Get-BottomLayerKitCheckSha256Bytes ([System.Text.Encoding]::UTF8.GetBytes($Text))
}

function Get-BottomLayerKitCheckFileHash([string]$Path) {
  if ([string]::IsNullOrWhiteSpace($Path) -or -not (Test-Path -LiteralPath $Path)) {
    return $null
  }
  $resolved = (Resolve-Path -LiteralPath $Path).ProviderPath
  $sha = [System.Security.Cryptography.SHA256]::Create()
  $stream = [System.IO.File]::OpenRead($resolved)
  try {
    $digest = $sha.ComputeHash($stream)
    return (($digest | ForEach-Object { $_.ToString('x2') }) -join '')
  } finally {
    $stream.Dispose()
    $sha.Dispose()
  }
}

function Get-BottomLayerKitCheckFileBytes([string]$Path) {
  if ([string]::IsNullOrWhiteSpace($Path) -or -not (Test-Path -LiteralPath $Path)) {
    return 0
  }
  return [int64](Get-Item -LiteralPath $Path).Length
}

function Test-BottomLayerKitLoggedFile([object]$Command, [string]$StreamName, [bool]$Required) {
  $pathField = "${StreamName}_path"
  $bytesField = "${StreamName}_bytes"
  $hashField = "${StreamName}_sha256"
  $path = Resolve-BottomLayerKitCheckPath "$($Command.$pathField)" $RootDir
  if ([string]::IsNullOrWhiteSpace($path)) {
    if ($Required) {
      Add-BottomLayerKitCheckError "command '$($Command.name)' $StreamName path is required"
    }
    return ''
  }
  if (-not (Test-Path -LiteralPath $path)) {
    Add-BottomLayerKitCheckError "command '$($Command.name)' $StreamName file not found: $path"
    return $path
  }
  if ([int64]$Command.$bytesField -ne (Get-BottomLayerKitCheckFileBytes $path)) {
    Add-BottomLayerKitCheckError "command '$($Command.name)' $StreamName bytes mismatch"
  }
  if ("$($Command.$hashField)" -ne (Get-BottomLayerKitCheckFileHash $path)) {
    Add-BottomLayerKitCheckError "command '$($Command.name)' $StreamName sha256 mismatch"
  }
  return $path
}

function Test-BottomLayerKitArtifact([object]$Artifact) {
  if ($null -eq $Artifact) {
    return
  }
  $label = "$($Artifact.label)"
  $path = Resolve-BottomLayerKitCheckPath "$($Artifact.path)" $RootDir
  if ([string]::IsNullOrWhiteSpace($path)) {
    Add-BottomLayerKitCheckError "artifact '$label' path is required"
    return
  }
  if (-not [bool]$Artifact.present) {
    Add-BottomLayerKitCheckError "artifact '$label' must be present"
    return
  }
  if (-not (Test-Path -LiteralPath $path)) {
    Add-BottomLayerKitCheckError "artifact '$label' file not found: $path"
    return
  }
  if ([int64]$Artifact.bytes -ne (Get-BottomLayerKitCheckFileBytes $path)) {
    Add-BottomLayerKitCheckError "artifact '$label' bytes mismatch"
  }
  if ("$($Artifact.sha256)" -ne (Get-BottomLayerKitCheckFileHash $path)) {
    Add-BottomLayerKitCheckError "artifact '$label' sha256 mismatch"
  }
}

if (-not (Test-Path -LiteralPath $KitPath)) {
  throw "bottom-layer live verification kit not found: $KitPath"
}

$resolvedKitPath = (Resolve-Path -LiteralPath $KitPath).ProviderPath
$kit = Get-Content -Raw -LiteralPath $resolvedKitPath | ConvertFrom-Json
if ($RootDir -eq '') {
  if ($kit.workspace_root -and "$($kit.workspace_root)" -ne '') {
    $RootDir = "$($kit.workspace_root)"
  } else {
    $RootDir = (Get-Location).ProviderPath
  }
}
if (Test-Path -LiteralPath $RootDir) {
  $RootDir = (Resolve-Path -LiteralPath $RootDir).ProviderPath
}

if ($kit.schema -ne 'isochronon.bottom-layer-live-verification-kit.v1') {
  Add-BottomLayerKitCheckError 'schema must be isochronon.bottom-layer-live-verification-kit.v1'
}
if ("$($kit.status)" -ne 'verification-kit-ready') {
  Add-BottomLayerKitCheckError 'status must be verification-kit-ready'
}
if ([bool]$kit.executes_live_io) {
  Add-BottomLayerKitCheckError 'executes_live_io must be false'
}
if ([bool]$kit.may_open_device_now) {
  Add-BottomLayerKitCheckError 'may_open_device_now must be false'
}
if ([bool]$kit.live_evidence_present) {
  Add-BottomLayerKitCheckError 'live_evidence_present must be false'
}
if ($RequireNoLiveExecution -and ([bool]$kit.executes_live_io -or [bool]$kit.may_open_device_now -or [bool]$kit.live_evidence_present)) {
  Add-BottomLayerKitCheckError '-RequireNoLiveExecution requires no live execution, no device open, and no live evidence claim'
}

$boundary = $kit.composition_boundary
if ("$($boundary.lockwire_protocol_stack_dependency)" -ne 'none') {
  Add-BottomLayerKitCheckError 'lockwire_protocol_stack_dependency must be none'
}
if ("$($boundary.protocol_stack_lockwire_dependency)" -ne 'none') {
  Add-BottomLayerKitCheckError 'protocol_stack_lockwire_dependency must be none'
}
if ("$($boundary.composition_seam)" -ne 'fieldbus_core provider harness') {
  Add-BottomLayerKitCheckError 'composition_seam must be fieldbus_core provider harness'
}
if ("$($boundary.provider_harness_boundary)" -ne 'fieldbus_core/*_harness') {
  Add-BottomLayerKitCheckError 'provider_harness_boundary must be fieldbus_core/*_harness'
}

$commandsTextPath = Resolve-BottomLayerKitCheckPath "$($kit.commands_text_path)" $RootDir
if (-not (Test-Path -LiteralPath $commandsTextPath)) {
  Add-BottomLayerKitCheckError "commands text not found: $commandsTextPath"
} elseif ((Get-BottomLayerKitCheckFileHash $commandsTextPath) -ne "$($kit.commands_text_sha256)") {
  Add-BottomLayerKitCheckError 'commands_text_sha256 mismatch'
}

$commands = @($kit.commands)
if ($commands.Count -ne 4) {
  Add-BottomLayerKitCheckError 'kit must record exactly four command logs'
}
foreach ($command in $commands) {
  if ([int]$command.exit_code -ne 0) {
    Add-BottomLayerKitCheckError "command '$($command.name)' exit_code must be 0"
  }
  $stdoutPath = Test-BottomLayerKitLoggedFile $command 'stdout' $true
  $null = Test-BottomLayerKitLoggedFile $command 'stderr' $true
  if ($stdoutPath -ne '' -and "$($command.name)" -match 'checker') {
    $stdout = Get-Content -Raw -LiteralPath $stdoutPath
    if ("$($command.name)" -match 'multitarget' -and $stdout -notmatch 'multitarget_link_evidence_handoff_suite_check=PASS') {
      Add-BottomLayerKitCheckError "checker command '$($command.name)' stdout must include multitarget pass marker"
    }
    if ("$($command.name)" -match 'provider' -and $stdout -notmatch 'provider_harness_handoff_manifest_check=PASS') {
      Add-BottomLayerKitCheckError "checker command '$($command.name)' stdout must include provider pass marker"
    }
  }
}

$multitarget = $kit.multitarget_suite
$multitargetPath = Resolve-BottomLayerKitCheckPath "$($multitarget.path)" $RootDir
if ($RequireMultitargetSuite -and -not (Test-Path -LiteralPath $multitargetPath)) {
  Add-BottomLayerKitCheckError "multitarget suite summary not found: $multitargetPath"
}
if (Test-Path -LiteralPath $multitargetPath) {
  if ((Get-BottomLayerKitCheckFileHash $multitargetPath) -ne "$($multitarget.sha256)") {
    Add-BottomLayerKitCheckError 'multitarget suite sha256 mismatch'
  }
  $suite = Get-Content -Raw -LiteralPath $multitargetPath | ConvertFrom-Json
  if ("$($suite.plan_digest)" -ne "$($multitarget.digest)") {
    Add-BottomLayerKitCheckError 'multitarget suite digest mismatch'
  }
  if ("$($suite.status)" -ne 'handoff-suite-ready') {
    Add-BottomLayerKitCheckError 'multitarget suite status must be handoff-suite-ready'
  }
  if ([int]$suite.target_count -ne 3 -or [int]$multitarget.target_count -ne 3) {
    Add-BottomLayerKitCheckError 'multitarget suite target_count must be 3'
  }
  if ([bool]$suite.executes_live_io -or [bool]$suite.may_open_device_now) {
    Add-BottomLayerKitCheckError 'multitarget suite must not execute or open device now'
  }
}

$provider = $kit.provider_manifest
$providerPath = Resolve-BottomLayerKitCheckPath "$($provider.path)" $RootDir
if ($RequireProviderManifest -and -not (Test-Path -LiteralPath $providerPath)) {
  Add-BottomLayerKitCheckError "provider harness manifest not found: $providerPath"
}
if (Test-Path -LiteralPath $providerPath) {
  if ((Get-BottomLayerKitCheckFileHash $providerPath) -ne "$($provider.sha256)") {
    Add-BottomLayerKitCheckError 'provider manifest sha256 mismatch'
  }
  $manifest = Get-Content -Raw -LiteralPath $providerPath | ConvertFrom-Json
  if ("$($manifest.manifest_digest)" -ne "$($provider.digest)") {
    Add-BottomLayerKitCheckError 'provider manifest digest mismatch'
  }
  if ("$($manifest.status)" -ne 'handoff-manifest-ready') {
    Add-BottomLayerKitCheckError 'provider manifest status must be handoff-manifest-ready'
  }
  if ([int]$manifest.provider_count -ne [int]$provider.provider_count) {
    Add-BottomLayerKitCheckError 'provider_count mismatch'
  }
  if ([int]$manifest.handoff_count -ne [int]$provider.handoff_count) {
    Add-BottomLayerKitCheckError 'handoff_count mismatch'
  }
  if ([int]$manifest.evidence_slot_count -ne [int]$provider.evidence_slot_count) {
    Add-BottomLayerKitCheckError 'evidence_slot_count mismatch'
  }
  if ([bool]$manifest.executes_live_io -or [bool]$manifest.may_open_device_now) {
    Add-BottomLayerKitCheckError 'provider manifest must not execute or open device now'
  }
  if ("$($manifest.protocol_stack_dependency)" -ne 'none') {
    Add-BottomLayerKitCheckError 'provider manifest protocol_stack_dependency must be none'
  }
}

if ($RequireBlockedLiveEvidence) {
  $requiredBlocked = @(
    'windows-npcap-live',
    'linux-raw-live',
    'stm32-threadx-board',
    'pcap-tshark-oracle',
    'device-interoperability'
  )
  $blockedIds = @($kit.blocked_live_evidence | ForEach-Object { "$($_.id)" })
  foreach ($blockedId in $requiredBlocked) {
    if ($blockedId -notin $blockedIds) {
      Add-BottomLayerKitCheckError "blocked live evidence id missing: $blockedId"
    }
  }
}

$migrationIds = @($kit.provider_live_cli_migration | ForEach-Object { "$($_.id)" })
foreach ($migrationId in @('moonecat-list-if-scan', 'profinet-dcp-rpc-pcap')) {
  if ($migrationId -notin $migrationIds) {
    Add-BottomLayerKitCheckError "provider live CLI migration id missing: $migrationId"
  }
}
foreach ($migration in @($kit.provider_live_cli_migration)) {
  if ("$($migration.to)" -notmatch '^fieldbus_core/') {
    Add-BottomLayerKitCheckError "provider live CLI migration '$($migration.id)' must target fieldbus_core"
  }
}

foreach ($artifact in @($kit.artifacts)) {
  Test-BottomLayerKitArtifact $artifact
}

$blockedDigestIds = (@($kit.blocked_live_evidence | ForEach-Object { "$($_.id)" }) -join ',')
$migrationDigestIds = (@($kit.provider_live_cli_migration | ForEach-Object { "$($_.id)" }) -join ',')
$digestText = @(
  'schema=isochronon.bottom-layer-live-verification-kit.v1',
  "status=$($kit.status)",
  "provider_filter=$($kit.provider_filter)",
  "target=$($kit.target)",
  "multitarget_sha256=$($multitarget.sha256)",
  "multitarget_digest=$($multitarget.digest)",
  "provider_sha256=$($provider.sha256)",
  "provider_digest=$($provider.digest)",
  "commands_text_sha256=$($kit.commands_text_sha256)",
  "blocked=$blockedDigestIds",
  "migration=$migrationDigestIds"
) -join "`n"
if ((Get-BottomLayerKitCheckStringHash $digestText) -ne "$($kit.kit_digest)") {
  Add-BottomLayerKitCheckError 'kit_digest mismatch'
}

if ($script:Errors.Count -gt 0) {
  Write-Output 'bottom_layer_live_verification_kit_check=FAIL'
  foreach ($err in $script:Errors) {
    Write-Output "error=$err"
  }
  exit 1
}

Write-Output 'bottom_layer_live_verification_kit_check=PASS'
Write-Output "status=$($kit.status)"
Write-Output "multitarget_digest=$($multitarget.digest)"
Write-Output "provider_digest=$($provider.digest)"
Write-Output "digest=$($kit.kit_digest)"
