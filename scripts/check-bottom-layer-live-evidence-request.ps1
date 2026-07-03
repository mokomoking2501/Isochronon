param(
  [Parameter(Mandatory = $true)]
  [string]$RequestPath,

  [string]$RootDir = '',
  [switch]$RequireVerificationKit,
  [switch]$RequireNoLiveExecution,
  [switch]$RequireAllTargets,
  [switch]$RequireCompletionCommand
)

$ErrorActionPreference = 'Stop'
$script:Errors = @()

function Add-LiveRequestCheckError([string]$Message) {
  $script:Errors += $Message
}

function Resolve-LiveRequestCheckPath([string]$Path, [string]$BaseDir) {
  if ([string]::IsNullOrWhiteSpace($Path)) {
    return ''
  }
  if ([System.IO.Path]::IsPathRooted($Path)) {
    return $Path
  }
  return Join-Path $BaseDir $Path
}

function Get-LiveRequestCheckSha256Bytes([byte[]]$Bytes) {
  $sha = [System.Security.Cryptography.SHA256]::Create()
  try {
    $digest = $sha.ComputeHash($Bytes)
    return (($digest | ForEach-Object { $_.ToString('x2') }) -join '')
  } finally {
    $sha.Dispose()
  }
}

function Get-LiveRequestCheckStringHash([string]$Text) {
  return Get-LiveRequestCheckSha256Bytes ([System.Text.Encoding]::UTF8.GetBytes($Text))
}

function Get-LiveRequestCheckFileHash([string]$Path) {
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

function Get-LiveRequestCheckFileBytes([string]$Path) {
  if ([string]::IsNullOrWhiteSpace($Path) -or -not (Test-Path -LiteralPath $Path)) {
    return 0
  }
  return [int64](Get-Item -LiteralPath $Path).Length
}

function Test-LiveRequestArtifact([object]$Artifact) {
  if ($null -eq $Artifact) {
    return
  }
  $label = "$($Artifact.label)"
  $path = Resolve-LiveRequestCheckPath "$($Artifact.path)" $RootDir
  if (-not [bool]$Artifact.present) {
    return
  }
  if (-not (Test-Path -LiteralPath $path)) {
    Add-LiveRequestCheckError "artifact '$label' file not found: $path"
    return
  }
  if ([int64]$Artifact.bytes -ne (Get-LiveRequestCheckFileBytes $path)) {
    Add-LiveRequestCheckError "artifact '$label' bytes mismatch"
  }
  if ("$($Artifact.sha256)" -ne (Get-LiveRequestCheckFileHash $path)) {
    Add-LiveRequestCheckError "artifact '$label' sha256 mismatch"
  }
}

if (-not (Test-Path -LiteralPath $RequestPath)) {
  throw "bottom-layer live evidence request not found: $RequestPath"
}

$resolvedRequestPath = (Resolve-Path -LiteralPath $RequestPath).ProviderPath
$request = Get-Content -Raw -LiteralPath $resolvedRequestPath | ConvertFrom-Json
if ($RootDir -eq '') {
  if ($request.workspace_root -and "$($request.workspace_root)" -ne '') {
    $RootDir = "$($request.workspace_root)"
  } else {
    $RootDir = (Get-Location).ProviderPath
  }
}
if (Test-Path -LiteralPath $RootDir) {
  $RootDir = (Resolve-Path -LiteralPath $RootDir).ProviderPath
}

if ($request.schema -ne 'isochronon.bottom-layer-live-evidence-request.v1') {
  Add-LiveRequestCheckError 'schema must be isochronon.bottom-layer-live-evidence-request.v1'
}
if ("$($request.status)" -ne 'request-ready') {
  Add-LiveRequestCheckError 'status must be request-ready'
}
if ([bool]$request.executes_live_io) {
  Add-LiveRequestCheckError 'executes_live_io must be false'
}
if ([bool]$request.may_open_device_now) {
  Add-LiveRequestCheckError 'may_open_device_now must be false'
}
if (-not [bool]$request.live_execution_delegated_to_operator) {
  Add-LiveRequestCheckError 'live_execution_delegated_to_operator must be true'
}
if ($RequireNoLiveExecution -and ([bool]$request.executes_live_io -or [bool]$request.may_open_device_now)) {
  Add-LiveRequestCheckError '-RequireNoLiveExecution requires generator-only behavior'
}

$kit = $request.verification_kit
if ($RequireVerificationKit -and -not [bool]$kit.present) {
  Add-LiveRequestCheckError '-RequireVerificationKit requires verification kit artifact'
}
if ([bool]$kit.present) {
  $kitPath = Resolve-LiveRequestCheckPath "$($kit.path)" $RootDir
  if (-not (Test-Path -LiteralPath $kitPath)) {
    Add-LiveRequestCheckError "verification kit not found: $kitPath"
  } else {
    if ((Get-LiveRequestCheckFileHash $kitPath) -ne "$($kit.sha256)") {
      Add-LiveRequestCheckError 'verification kit sha256 mismatch'
    }
    $kitJson = Get-Content -Raw -LiteralPath $kitPath | ConvertFrom-Json
    if ("$($kitJson.kit_digest)" -ne "$($kit.digest)") {
      Add-LiveRequestCheckError 'verification kit digest mismatch'
    }
  }
}

$commands = @($request.commands)
if ($commands.Count -ne 10) {
  Add-LiveRequestCheckError 'request must contain exactly 10 commands'
}
$targets = @($request.targets)
foreach ($targetName in @('windows-npcap', 'linux-raw', 'stm32-threadx')) {
  $targetMatches = @($targets | Where-Object { "$($_.target)" -eq $targetName })
  if ($targetMatches.Count -ne 1) {
    Add-LiveRequestCheckError "target '$targetName' must appear exactly once"
  }
  if ($RequireAllTargets) {
    $commandMatches = @($commands | Where-Object { "$($_.target)" -eq $targetName })
    if ($targetName -in @('windows-npcap', 'linux-raw') -and $commandMatches.Count -ne 3) {
      Add-LiveRequestCheckError "$targetName must have exactly three commands"
    }
    if ($targetName -eq 'stm32-threadx' -and $commandMatches.Count -ne 2) {
      Add-LiveRequestCheckError "$targetName must have exactly two commands"
    }
  }
}

$liveCommands = @($commands | Where-Object { [bool]$_.may_open_device_when_run })
if ($liveCommands.Count -ne 2) {
  Add-LiveRequestCheckError 'exactly two commands may open devices: windows and linux guarded live run'
}
foreach ($cmd in $commands) {
  if (-not [bool]$cmd.must_be_run_by_operator) {
    Add-LiveRequestCheckError "command '$($cmd.name)' must_be_run_by_operator must be true"
  }
  if ([string]::IsNullOrWhiteSpace("$($cmd.command_text)")) {
    Add-LiveRequestCheckError "command '$($cmd.name)' command_text is required"
  }
}
if ($RequireCompletionCommand) {
  $completionCommands = @($commands | Where-Object { "$($_.phase)" -eq 'check-completion' -and "$($_.command_text)" -match 'check-bottom-layer-live-evidence-completion.ps1' })
  if ($completionCommands.Count -ne 1) {
    Add-LiveRequestCheckError 'completion checker command is required'
  }
  if ($completionCommands.Count -eq 1 -and "$($completionCommands[0].command_text)" -notmatch '-RequireComplete') {
    Add-LiveRequestCheckError 'completion checker command must require complete evidence'
  }
}

$commandsTextPath = Resolve-LiveRequestCheckPath "$($request.commands_text_path)" $RootDir
if (-not (Test-Path -LiteralPath $commandsTextPath)) {
  Add-LiveRequestCheckError "commands text not found: $commandsTextPath"
} elseif ((Get-LiveRequestCheckFileHash $commandsTextPath) -ne "$($request.commands_text_sha256)") {
  Add-LiveRequestCheckError 'commands_text_sha256 mismatch'
}

foreach ($artifact in @($request.artifacts)) {
  Test-LiveRequestArtifact $artifact
}

$targetDigestText = (@($targets | ForEach-Object { "$($_.target)|$($_.required_artifact)|$($_.command_count)" }) -join "`n")
$commandDigestText = (@($commands | ForEach-Object { "$($_.target)|$($_.phase)|$($_.name)|$($_.may_open_device_when_run)|$($_.command_text)" }) -join "`n")
$digestText = @(
  'schema=isochronon.bottom-layer-live-evidence-request.v1',
  "kit_sha256=$($kit.sha256)",
  "kit_digest=$($kit.digest)",
  "windows_interface=$($request.windows_interface_name)",
  "linux_interface=$($request.linux_interface_name)",
  "board_id=$($request.board_id)",
  "targets=$targetDigestText",
  "commands=$commandDigestText",
  "commands_text_sha256=$($request.commands_text_sha256)"
) -join "`n"
if ((Get-LiveRequestCheckStringHash $digestText) -ne "$($request.request_digest)") {
  Add-LiveRequestCheckError 'request_digest mismatch'
}

if ($script:Errors.Count -gt 0) {
  Write-Output 'bottom_layer_live_evidence_request_check=FAIL'
  foreach ($err in $script:Errors) {
    Write-Output "error=$err"
  }
  exit 1
}

Write-Output 'bottom_layer_live_evidence_request_check=PASS'
Write-Output "target_count=$($targets.Count)"
Write-Output "command_count=$($commands.Count)"
Write-Output "digest=$($request.request_digest)"
