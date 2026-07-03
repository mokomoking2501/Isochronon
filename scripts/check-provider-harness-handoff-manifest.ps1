param(
  [Parameter(Mandatory = $true)]
  [string]$ManifestPath,

  [string]$RootDir = '',
  [switch]$RequireNoLiveExecution,
  [switch]$RequireBothProviders,
  [switch]$RequireEvidenceSlots
)

$ErrorActionPreference = 'Stop'
$script:Errors = @()

function Add-ProviderHarnessManifestCheckError([string]$Message) {
  $script:Errors += $Message
}

function Resolve-ProviderHarnessManifestCheckPath([string]$Path, [string]$BaseDir) {
  if ([string]::IsNullOrWhiteSpace($Path)) {
    return ''
  }
  if ([System.IO.Path]::IsPathRooted($Path)) {
    return $Path
  }
  return Join-Path $BaseDir $Path
}

function Get-ProviderHarnessManifestCheckSha256Bytes([byte[]]$Bytes) {
  $sha = [System.Security.Cryptography.SHA256]::Create()
  try {
    $digest = $sha.ComputeHash($Bytes)
    return (($digest | ForEach-Object { $_.ToString('x2') }) -join '')
  } finally {
    $sha.Dispose()
  }
}

function Get-ProviderHarnessManifestCheckStringHash([string]$Text) {
  return Get-ProviderHarnessManifestCheckSha256Bytes ([System.Text.Encoding]::UTF8.GetBytes($Text))
}

function Get-ProviderHarnessManifestCheckFileHash([string]$Path) {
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

function Get-ProviderHarnessManifestCheckFileBytes([string]$Path) {
  if ([string]::IsNullOrWhiteSpace($Path) -or -not (Test-Path -LiteralPath $Path)) {
    return 0
  }
  return [int64](Get-Item -LiteralPath $Path).Length
}

function Test-ProviderHarnessManifestArtifact([object]$Artifact) {
  if ($null -eq $Artifact) {
    return
  }
  $label = "$($Artifact.label)"
  $path = Resolve-ProviderHarnessManifestCheckPath "$($Artifact.path)" $RootDir
  if ([string]::IsNullOrWhiteSpace($path)) {
    Add-ProviderHarnessManifestCheckError "artifact '$label' path is required"
    return
  }
  if (-not [bool]$Artifact.present) {
    Add-ProviderHarnessManifestCheckError "artifact '$label' must be present"
    return
  }
  if (-not (Test-Path -LiteralPath $path)) {
    Add-ProviderHarnessManifestCheckError "artifact '$label' file not found: $path"
    return
  }
  if ([int64]$Artifact.bytes -ne (Get-ProviderHarnessManifestCheckFileBytes $path)) {
    Add-ProviderHarnessManifestCheckError "artifact '$label' bytes mismatch"
  }
  if ("$($Artifact.sha256)" -ne (Get-ProviderHarnessManifestCheckFileHash $path)) {
    Add-ProviderHarnessManifestCheckError "artifact '$label' sha256 mismatch"
  }
}

if (-not (Test-Path -LiteralPath $ManifestPath)) {
  throw "provider harness handoff manifest not found: $ManifestPath"
}

$resolvedManifestPath = (Resolve-Path -LiteralPath $ManifestPath).ProviderPath
$manifest = Get-Content -Raw -LiteralPath $resolvedManifestPath | ConvertFrom-Json
if ($RootDir -eq '') {
  if ($manifest.workspace_root -and "$($manifest.workspace_root)" -ne '') {
    $RootDir = "$($manifest.workspace_root)"
  } else {
    $RootDir = (Get-Location).ProviderPath
  }
}
if (Test-Path -LiteralPath $RootDir) {
  $RootDir = (Resolve-Path -LiteralPath $RootDir).ProviderPath
}

if ($manifest.schema -ne 'fieldbus_core.provider-harness-handoff-manifest.v1') {
  Add-ProviderHarnessManifestCheckError 'schema must be fieldbus_core.provider-harness-handoff-manifest.v1'
}
if ("$($manifest.status)" -ne 'handoff-manifest-ready') {
  Add-ProviderHarnessManifestCheckError 'status must be handoff-manifest-ready'
}
if ([bool]$manifest.executes_live_io) {
  Add-ProviderHarnessManifestCheckError 'executes_live_io must be false'
}
if ([bool]$manifest.may_open_device_now) {
  Add-ProviderHarnessManifestCheckError 'may_open_device_now must be false'
}
if ($RequireNoLiveExecution -and ([bool]$manifest.executes_live_io -or [bool]$manifest.may_open_device_now)) {
  Add-ProviderHarnessManifestCheckError '-RequireNoLiveExecution requires no live execution'
}
if ("$($manifest.protocol_stack_dependency)" -ne 'none') {
  Add-ProviderHarnessManifestCheckError 'protocol_stack_dependency must be none'
}
if ("$($manifest.provider_harness_boundary)" -ne 'fieldbus_core/*_harness') {
  Add-ProviderHarnessManifestCheckError 'provider_harness_boundary must be fieldbus_core/*_harness'
}

$command = $manifest.command
if ([int]$command.exit_code -ne 0) {
  Add-ProviderHarnessManifestCheckError 'fieldbus harness command exit_code must be 0'
}
$stdoutPath = Resolve-ProviderHarnessManifestCheckPath "$($command.stdout_path)" $RootDir
$stderrPath = Resolve-ProviderHarnessManifestCheckPath "$($command.stderr_path)" $RootDir
foreach ($path in @($stdoutPath, $stderrPath)) {
  if (-not (Test-Path -LiteralPath $path)) {
    Add-ProviderHarnessManifestCheckError "command log not found: $path"
  }
}
if ((Test-Path -LiteralPath $stdoutPath) -and [int64]$command.stdout_bytes -ne (Get-ProviderHarnessManifestCheckFileBytes $stdoutPath)) {
  Add-ProviderHarnessManifestCheckError 'stdout bytes mismatch'
}
if ((Test-Path -LiteralPath $stdoutPath) -and "$($command.stdout_sha256)" -ne (Get-ProviderHarnessManifestCheckFileHash $stdoutPath)) {
  Add-ProviderHarnessManifestCheckError 'stdout sha256 mismatch'
}
if ((Test-Path -LiteralPath $stderrPath) -and [int64]$command.stderr_bytes -ne (Get-ProviderHarnessManifestCheckFileBytes $stderrPath)) {
  Add-ProviderHarnessManifestCheckError 'stderr bytes mismatch'
}
if ((Test-Path -LiteralPath $stderrPath) -and "$($command.stderr_sha256)" -ne (Get-ProviderHarnessManifestCheckFileHash $stderrPath)) {
  Add-ProviderHarnessManifestCheckError 'stderr sha256 mismatch'
}

$stdoutLines = @()
if (Test-Path -LiteralPath $stdoutPath) {
  $stdoutText = Get-Content -Raw -LiteralPath $stdoutPath
  $stdoutLines = @($stdoutText -split "`r?`n" | Where-Object { $_ -ne '' })
}

$commandsTextPath = Resolve-ProviderHarnessManifestCheckPath "$($manifest.commands_text_path)" $RootDir
if (-not (Test-Path -LiteralPath $commandsTextPath)) {
  Add-ProviderHarnessManifestCheckError "commands text not found: $commandsTextPath"
} elseif ((Get-ProviderHarnessManifestCheckFileHash $commandsTextPath) -ne "$($manifest.commands_text_sha256)") {
  Add-ProviderHarnessManifestCheckError 'commands_text_sha256 mismatch'
}

$providers = @($manifest.providers)
$handoffs = @($manifest.handoffs)
if ([int]$manifest.provider_count -ne $providers.Count) {
  Add-ProviderHarnessManifestCheckError 'provider_count mismatch'
}
if ([int]$manifest.handoff_count -ne $handoffs.Count) {
  Add-ProviderHarnessManifestCheckError 'handoff_count mismatch'
}
if ($RequireEvidenceSlots -and [int]$manifest.evidence_slot_count -ne $handoffs.Count) {
  Add-ProviderHarnessManifestCheckError '-RequireEvidenceSlots requires one evidence slot per handoff'
}

$providerNames = @($providers | ForEach-Object { "$($_.provider)" })
if ($RequireBothProviders) {
  if ('moonecat' -notin $providerNames) {
    Add-ProviderHarnessManifestCheckError 'moonecat provider summary is missing'
  }
  if ('profinet' -notin $providerNames) {
    Add-ProviderHarnessManifestCheckError 'profinet provider summary is missing'
  }
}

foreach ($provider in $providers) {
  if ("$($provider.summary_line)" -notin $stdoutLines) {
    Add-ProviderHarnessManifestCheckError "provider '$($provider.provider)' summary_line is not present in stdout"
  }
  if ([int]$provider.live_default_open_allowed_count -ne 0) {
    Add-ProviderHarnessManifestCheckError "provider '$($provider.provider)' live_default_open_allowed_count must be 0"
  }
  if ([int]$provider.lockwire_dependency_count -ne 0) {
    Add-ProviderHarnessManifestCheckError "provider '$($provider.provider)' lockwire_dependency_count must be 0"
  }
  if ("$($provider.live_evidence_present)" -ne 'false') {
    Add-ProviderHarnessManifestCheckError "provider '$($provider.provider)' live_evidence_present must be false"
  }
}

foreach ($handoff in $handoffs) {
  if ("$($handoff.line)" -notin $stdoutLines) {
    Add-ProviderHarnessManifestCheckError "handoff '$($handoff.command)' line is not present in stdout"
  }
  if ("$($handoff.provider)" -notin @('moonecat', 'profinet')) {
    Add-ProviderHarnessManifestCheckError "unknown handoff provider: $($handoff.provider)"
  }
  if ([string]::IsNullOrWhiteSpace("$($handoff.command)")) {
    Add-ProviderHarnessManifestCheckError 'handoff command is required'
  }
  if ([string]::IsNullOrWhiteSpace("$($handoff.capability)")) {
    Add-ProviderHarnessManifestCheckError "handoff '$($handoff.command)' capability is required"
  }
  if ([string]::IsNullOrWhiteSpace("$($handoff.required_binding_id)")) {
    Add-ProviderHarnessManifestCheckError "handoff '$($handoff.command)' binding is required"
  }
  if ([string]::IsNullOrWhiteSpace("$($handoff.manual_evidence_slot)")) {
    Add-ProviderHarnessManifestCheckError "handoff '$($handoff.command)' evidence slot is required"
  }
  if (-not "$($handoff.provider_harness_entry)".StartsWith('fieldbus_core/')) {
    Add-ProviderHarnessManifestCheckError "handoff '$($handoff.command)' provider harness entry must stay in fieldbus_core"
  }
}

foreach ($artifact in @($manifest.artifacts)) {
  Test-ProviderHarnessManifestArtifact $artifact
}

$digestSource = [ordered]@{
  schema = 'fieldbus_core.provider-harness-handoff-manifest.v1'
  provider_filter = "$($manifest.provider_filter)"
  target = "$($manifest.target)"
  provider_count = [int]$manifest.provider_count
  handoff_count = [int]$manifest.handoff_count
  evidence_slot_count = [int]$manifest.evidence_slot_count
  stdout_sha256 = "$($command.stdout_sha256)"
  commands_text_sha256 = "$($manifest.commands_text_sha256)"
  provider_lines = @($providers | ForEach-Object { "$($_.summary_line)" })
  handoff_lines = @($handoffs | ForEach-Object { "$($_.line)" })
}
$expectedDigest = Get-ProviderHarnessManifestCheckStringHash ($digestSource | ConvertTo-Json -Depth 8 -Compress)
if ("$($manifest.manifest_digest)" -ne $expectedDigest) {
  Add-ProviderHarnessManifestCheckError 'manifest_digest mismatch'
}

if ($script:Errors.Count -gt 0) {
  Write-Output 'provider_harness_handoff_manifest_check=FAIL'
  foreach ($err in $script:Errors) {
    Write-Output "error=$err"
  }
  exit 1
}

Write-Output 'provider_harness_handoff_manifest_check=PASS'
Write-Output "provider_count=$($providers.Count)"
Write-Output "handoff_count=$($handoffs.Count)"
Write-Output "digest=$($manifest.manifest_digest)"
