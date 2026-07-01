param(
  [Parameter(Mandatory = $true)]
  [string]$ManifestPath,

  [string]$RootDir = '',
  [switch]$RequireNoLiveAttempt,
  [switch]$RequireLiveAttempt,
  [switch]$RequirePcapArtifactChecks,
  [switch]$AllowFailedCommands
)

$ErrorActionPreference = 'Stop'
$script:Errors = @()

function Add-CheckError([string]$Message) {
  $script:Errors += $Message
}

function Resolve-EvidencePath([string]$Path) {
  if ($Path -eq '') {
    return ''
  }
  if ([System.IO.Path]::IsPathRooted($Path)) {
    return $Path
  }
  return Join-Path $RootDir $Path
}

function Get-EvidenceFileBytes([string]$Path) {
  if (-not (Test-Path -LiteralPath $Path)) {
    return 0
  }
  return [int64](Get-Item -LiteralPath $Path).Length
}

function Get-EvidenceFileHash([string]$Path) {
  if (-not (Test-Path -LiteralPath $Path)) {
    return $null
  }
  $resolved = (Resolve-Path -LiteralPath $Path).ProviderPath
  $sha = [System.Security.Cryptography.SHA256]::Create()
  $stream = [System.IO.File]::OpenRead($resolved)
  try {
    $bytes = $sha.ComputeHash($stream)
    return (($bytes | ForEach-Object { $_.ToString('x2') }) -join '')
  } finally {
    $stream.Dispose()
    $sha.Dispose()
  }
}

function Require-String([object]$Value, [string]$Field) {
  if ($null -eq $Value -or "$Value" -eq '') {
    Add-CheckError "$Field is required"
  }
}

if ($RootDir -eq '') {
  $RootDir = (Get-Location).ProviderPath
}

if (-not (Test-Path -LiteralPath $ManifestPath)) {
  throw "Manifest not found: $ManifestPath"
}

$manifest = Get-Content -Raw -LiteralPath $ManifestPath | ConvertFrom-Json
$commands = @($manifest.commands)

if ($manifest.schema -ne 'lockwire.native-live-preflight.v1') {
  Add-CheckError "schema must be lockwire.native-live-preflight.v1"
}
if ($manifest.run_status -notin @('passed', 'failed')) {
  Add-CheckError "run_status must be passed or failed"
}
if ($RequireNoLiveAttempt -and $RequireLiveAttempt) {
  Add-CheckError '-RequireNoLiveAttempt and -RequireLiveAttempt are mutually exclusive'
}
if (-not $AllowFailedCommands -and $manifest.run_status -eq 'failed') {
  Add-CheckError 'run_status is failed'
}

if ([int]$manifest.command_count -ne $commands.Count) {
  Add-CheckError "command_count does not match commands length"
}

$executedCount = @($commands | Where-Object { $_.executed }).Count
$passedCount = @($commands | Where-Object { $_.status -eq 'passed' }).Count
$failedCount = @($commands | Where-Object { $_.status -eq 'failed' }).Count
$mayOpenCount = @($commands | Where-Object { $_.may_open_nic }).Count

if ([int]$manifest.executed_command_count -ne $executedCount) {
  Add-CheckError "executed_command_count does not match commands"
}
if ([int]$manifest.passed_command_count -ne $passedCount) {
  Add-CheckError "passed_command_count does not match commands"
}
if ([int]$manifest.failed_command_count -ne $failedCount) {
  Add-CheckError "failed_command_count does not match commands"
}
if ([int]$manifest.may_open_nic_command_count -ne $mayOpenCount) {
  Add-CheckError "may_open_nic_command_count does not match commands"
}
if (-not $AllowFailedCommands -and $failedCount -ne 0) {
  Add-CheckError "failed command count is $failedCount"
}

if ($RequireNoLiveAttempt) {
  if ($manifest.live_attempt_permitted) {
    Add-CheckError 'live_attempt_permitted must be false'
  }
  if ($mayOpenCount -ne 0) {
    Add-CheckError "may_open_nic command count must be 0"
  }
}
if ($RequireLiveAttempt) {
  if (-not $manifest.live_attempt_permitted) {
    Add-CheckError 'live_attempt_permitted must be true'
  }
  if ($mayOpenCount -eq 0) {
    Add-CheckError 'at least one may_open_nic command is required'
  }
}

$pcapCheckCommands = @(
  $commands | Where-Object {
    "$($_.command)" -like '*check-native-pcap-artifact.ps1*'
  }
)

if ($RequirePcapArtifactChecks) {
  if (-not $manifest.pcap_artifact_check_requested) {
    Add-CheckError 'pcap_artifact_check_requested must be true'
  }
  if ("$($manifest.pcap_artifact_checker)" -eq '') {
    Add-CheckError 'pcap_artifact_checker is required'
  }
  if ($pcapCheckCommands.Count -eq 0) {
    Add-CheckError 'at least one pcap artifact checker command is required'
  }
}

for ($i = 0; $i -lt $pcapCheckCommands.Count; $i += 1) {
  $command = $pcapCheckCommands[$i]
  if ($command.may_open_nic) {
    Add-CheckError "pcap checker command[$i] must not be marked may_open_nic"
  }
  if (@($command.args | Where-Object { "$_" -eq '-PcapPath' }).Count -eq 0) {
    Add-CheckError "pcap checker command[$i] must include -PcapPath"
  }
  if (@($command.args | Where-Object { "$_" -eq '-RequireEtherType' }).Count -eq 0) {
    Add-CheckError "pcap checker command[$i] must include -RequireEtherType"
  }
}

for ($i = 0; $i -lt $commands.Count; $i += 1) {
  $command = $commands[$i]
  $prefix = "commands[$i]"

  if ([int]$command.index -ne ($i + 1)) {
    Add-CheckError "$prefix.index must be $($i + 1)"
  }
  Require-String $command.name "$prefix.name"
  Require-String $command.command "$prefix.command"
  if (@($command.args).Count -eq 0) {
    Add-CheckError "$prefix.args must not be empty"
  }
  if ($command.status -notin @('planned', 'running', 'passed', 'failed')) {
    Add-CheckError "$prefix.status is invalid"
  }
  if ($command.status -eq 'running') {
    Add-CheckError "$prefix.status must not remain running in a final manifest"
  }
  if ($command.executed) {
    if ($null -eq $command.exit_code) {
      Add-CheckError "$prefix.exit_code is required for executed command"
    }
    if ($command.status -eq 'passed' -and [int]$command.exit_code -ne 0) {
      Add-CheckError "$prefix passed with non-zero exit_code"
    }
    if ($command.status -eq 'failed' -and [int]$command.exit_code -eq 0) {
      Add-CheckError "$prefix failed with zero exit_code"
    }

    foreach ($streamName in @('stdout', 'stderr')) {
      $pathField = "${streamName}_path"
      $bytesField = "${streamName}_bytes"
      $hashField = "${streamName}_sha256"
      $relativePath = "$($command.$pathField)"
      if ($relativePath -eq '') {
        Add-CheckError "$prefix.$pathField is required"
        continue
      }
      $resolvedPath = Resolve-EvidencePath $relativePath
      if (-not (Test-Path -LiteralPath $resolvedPath)) {
        Add-CheckError "$prefix.$pathField does not exist: $relativePath"
        continue
      }
      $actualBytes = Get-EvidenceFileBytes $resolvedPath
      if ([int64]$command.$bytesField -ne $actualBytes) {
        Add-CheckError "$prefix.$bytesField mismatch"
      }
      $actualHash = Get-EvidenceFileHash $resolvedPath
      if ("$($command.$hashField)" -ne $actualHash) {
        Add-CheckError "$prefix.$hashField mismatch"
      }
    }
  } elseif ($command.status -ne 'planned') {
    Add-CheckError "$prefix not executed command must remain planned"
  }
}

if ($script:Errors.Count -ne 0) {
  foreach ($errorText in $script:Errors) {
    Write-Output "ERROR: $errorText"
  }
  throw "native preflight manifest check failed with $($script:Errors.Count) error(s)"
}

Write-Output "native-preflight-manifest-check schema=$($manifest.schema) status=$($manifest.run_status) commands=$($commands.Count) executed=$executedCount may_open_nic=$mayOpenCount live_attempt_permitted=$($manifest.live_attempt_permitted)"
Write-Output "manifest_check=PASS path=$ManifestPath"
