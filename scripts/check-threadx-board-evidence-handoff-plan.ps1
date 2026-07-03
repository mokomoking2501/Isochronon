param(
  [Parameter(Mandatory = $true)]
  [string]$PlanPath,

  [string]$RootDir = '',
  [switch]$RequireNoLiveExecution,
  [switch]$RequireBlockedTemplate
)

$ErrorActionPreference = 'Stop'
$script:Errors = @()

function Add-ThreadxHandoffCheckError([string]$Message) {
  $script:Errors += $Message
}

function Resolve-ThreadxHandoffCheckPath([string]$Path, [string]$BaseDir) {
  if ([string]::IsNullOrWhiteSpace($Path)) {
    return ''
  }
  if ([System.IO.Path]::IsPathRooted($Path)) {
    return $Path
  }
  return Join-Path $BaseDir $Path
}

function Resolve-ThreadxHandoffComparablePath([string]$Path, [string]$BaseDir) {
  $resolved = Resolve-ThreadxHandoffCheckPath $Path $BaseDir
  if ([string]::IsNullOrWhiteSpace($resolved)) {
    return ''
  }
  if (Test-Path -LiteralPath $resolved) {
    return (Resolve-Path -LiteralPath $resolved).ProviderPath
  }
  return [System.IO.Path]::GetFullPath($resolved)
}

function Get-ThreadxHandoffCheckSha256Bytes([byte[]]$Bytes) {
  $sha = [System.Security.Cryptography.SHA256]::Create()
  try {
    $digest = $sha.ComputeHash($Bytes)
    return (($digest | ForEach-Object { $_.ToString('x2') }) -join '')
  } finally {
    $sha.Dispose()
  }
}

function Get-ThreadxHandoffCheckStringHash([string]$Text) {
  return Get-ThreadxHandoffCheckSha256Bytes ([System.Text.Encoding]::UTF8.GetBytes($Text))
}

function Get-ThreadxHandoffCheckFileHash([string]$Path) {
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

function Get-ThreadxHandoffCheckFileBytes([string]$Path) {
  if ([string]::IsNullOrWhiteSpace($Path) -or -not (Test-Path -LiteralPath $Path)) {
    return 0
  }
  return [int64](Get-Item -LiteralPath $Path).Length
}

function Get-ThreadxHandoffCommandArgs([object]$Command) {
  return @($Command.args | ForEach-Object { "$_" })
}

function Test-ThreadxHandoffArg([object]$Command, [string]$Arg) {
  return @((Get-ThreadxHandoffCommandArgs $Command) | Where-Object { "$_" -eq $Arg }).Count -ne 0
}

function Get-ThreadxHandoffArgValue([object]$Command, [string]$Arg) {
  $args = @(Get-ThreadxHandoffCommandArgs $Command)
  for ($i = 0; $i -lt $args.Count - 1; $i += 1) {
    if ($args[$i] -eq $Arg) {
      return $args[$i + 1]
    }
  }
  return ''
}

function Test-ThreadxHandoffDangerousArgs([object]$Command, [string]$Label) {
  foreach ($arg in @('-Command', '-EncodedCommand', '-NoExit')) {
    if (Test-ThreadxHandoffArg $Command $arg) {
      Add-ThreadxHandoffCheckError "command '$Label' must not include $arg"
    }
  }
}

function Test-ThreadxHandoffScriptCommand(
  [object]$Command,
  [string]$ExpectedName,
  [string]$ExpectedFile,
  [bool]$ExpectedCompletePackage
) {
  if ($null -eq $Command) {
    Add-ThreadxHandoffCheckError "command '$ExpectedName' is missing"
    return
  }
  if ("$($Command.name)" -ne $ExpectedName) {
    Add-ThreadxHandoffCheckError "command name must be '$ExpectedName'"
  }
  if ([bool]$Command.may_open_device_when_run) {
    Add-ThreadxHandoffCheckError "command '$ExpectedName' must not be able to open a device by itself"
  }
  if ([bool]$Command.executes_now) {
    Add-ThreadxHandoffCheckError "command '$ExpectedName' must not execute during handoff consumption"
  }
  if ([bool]$Command.requires_complete_evidence_package -ne $ExpectedCompletePackage) {
    Add-ThreadxHandoffCheckError "command '$ExpectedName' complete-evidence flag mismatch"
  }
  if ((Get-ThreadxHandoffArgValue $Command '-File') -ne $ExpectedFile) {
    Add-ThreadxHandoffCheckError "command '$ExpectedName' -File must be $ExpectedFile"
  }
  Test-ThreadxHandoffDangerousArgs $Command $ExpectedName
}

function Test-ThreadxHandoffLoggedFile([object]$Check, [string]$StreamName, [bool]$Required) {
  $pathField = "${StreamName}_path"
  $bytesField = "${StreamName}_bytes"
  $hashField = "${StreamName}_sha256"
  $path = Resolve-ThreadxHandoffCheckPath "$($Check.$pathField)" $RootDir
  if ([string]::IsNullOrWhiteSpace($path)) {
    if ($Required) {
      Add-ThreadxHandoffCheckError "check '$($Check.name)' $StreamName path is required"
    }
    return ''
  }
  if (-not (Test-Path -LiteralPath $path)) {
    Add-ThreadxHandoffCheckError "check '$($Check.name)' $StreamName file not found: $path"
    return $path
  }
  if ([int64]$Check.$bytesField -ne (Get-ThreadxHandoffCheckFileBytes $path)) {
    Add-ThreadxHandoffCheckError "check '$($Check.name)' $StreamName bytes mismatch"
  }
  if ("$($Check.$hashField)" -ne (Get-ThreadxHandoffCheckFileHash $path)) {
    Add-ThreadxHandoffCheckError "check '$($Check.name)' $StreamName sha256 mismatch"
  }
  return $path
}

function Test-ThreadxHandoffArtifact([object]$Artifact) {
  if ($null -eq $Artifact) {
    return
  }
  $label = "$($Artifact.label)"
  $path = Resolve-ThreadxHandoffCheckPath "$($Artifact.path)" $RootDir
  if ([string]::IsNullOrWhiteSpace($path)) {
    Add-ThreadxHandoffCheckError "artifact '$label' path is required"
    return
  }
  if (-not [bool]$Artifact.present) {
    Add-ThreadxHandoffCheckError "artifact '$label' must be present"
    return
  }
  if (-not (Test-Path -LiteralPath $path)) {
    Add-ThreadxHandoffCheckError "artifact '$label' file not found: $path"
    return
  }
  if ([int64]$Artifact.bytes -ne (Get-ThreadxHandoffCheckFileBytes $path)) {
    Add-ThreadxHandoffCheckError "artifact '$label' bytes mismatch"
  }
  if ("$($Artifact.sha256)" -ne (Get-ThreadxHandoffCheckFileHash $path)) {
    Add-ThreadxHandoffCheckError "artifact '$label' sha256 mismatch"
  }
}

function Get-ThreadxHandoffArtifact([object[]]$Artifacts, [string]$Label) {
  $matches = @($Artifacts | Where-Object { "$($_.label)" -eq $Label })
  if ($matches.Count -eq 0) {
    Add-ThreadxHandoffCheckError "artifact '$Label' is missing"
    return $null
  }
  if ($matches.Count -gt 1) {
    Add-ThreadxHandoffCheckError "artifact '$Label' appears more than once"
  }
  return $matches[0]
}

if (-not (Test-Path -LiteralPath $PlanPath)) {
  throw "ThreadX board evidence handoff plan not found: $PlanPath"
}

$resolvedPlanPath = (Resolve-Path -LiteralPath $PlanPath).ProviderPath
$plan = Get-Content -Raw -LiteralPath $resolvedPlanPath | ConvertFrom-Json

if ($RootDir -eq '') {
  if ($plan.workspace_root -and "$($plan.workspace_root)" -ne '') {
    $RootDir = "$($plan.workspace_root)"
  } else {
    $RootDir = (Get-Location).ProviderPath
  }
}
if (Test-Path -LiteralPath $RootDir) {
  $RootDir = (Resolve-Path -LiteralPath $RootDir).ProviderPath
}

if ($plan.schema -ne 'lockwire.threadx-board-evidence-handoff.v1') {
  Add-ThreadxHandoffCheckError 'schema must be lockwire.threadx-board-evidence-handoff.v1'
}
if ($plan.target -ne 'stm32-threadx') {
  Add-ThreadxHandoffCheckError 'target must be stm32-threadx'
}
if ("$($plan.status)" -notin @('blocked-template-ready', 'failed')) {
  Add-ThreadxHandoffCheckError 'status must be blocked-template-ready or failed'
}
if ($RequireBlockedTemplate -and "$($plan.status)" -ne 'blocked-template-ready') {
  Add-ThreadxHandoffCheckError '-RequireBlockedTemplate requires status=blocked-template-ready'
}
if ([bool]$plan.executes_live_io) {
  Add-ThreadxHandoffCheckError 'executes_live_io must be false'
}
if ([bool]$plan.may_open_device_now) {
  Add-ThreadxHandoffCheckError 'may_open_device_now must be false'
}
if ($RequireNoLiveExecution -and ([bool]$plan.executes_live_io -or [bool]$plan.may_open_device_now)) {
  Add-ThreadxHandoffCheckError '-RequireNoLiveExecution requires no execution and no device open now'
}
if ([string]::IsNullOrWhiteSpace("$($plan.board_id)")) {
  Add-ThreadxHandoffCheckError 'board_id is required'
}
if ([bool]$plan.live_evidence_present) {
  Add-ThreadxHandoffCheckError 'live_evidence_present must be false for the handoff template'
}
if ([int]$plan.requirement_count -ne 10) {
  Add-ThreadxHandoffCheckError 'requirement_count must be 10'
}
if ([int]$plan.blocked_count -ne 10) {
  Add-ThreadxHandoffCheckError 'blocked_count must be 10'
}

$commandsTextPath = Resolve-ThreadxHandoffCheckPath "$($plan.commands_text_path)" $RootDir
if (-not (Test-Path -LiteralPath $commandsTextPath)) {
  Add-ThreadxHandoffCheckError "commands text not found: $commandsTextPath"
} elseif ((Get-ThreadxHandoffCheckFileHash $commandsTextPath) -ne "$($plan.commands_text_sha256)") {
  Add-ThreadxHandoffCheckError 'commands_text_sha256 mismatch'
}

$summaryPath = Resolve-ThreadxHandoffCheckPath "$($plan.source_summary_path)" $RootDir
if (-not (Test-Path -LiteralPath $summaryPath)) {
  Add-ThreadxHandoffCheckError "source summary not found: $summaryPath"
} elseif ((Get-ThreadxHandoffCheckFileHash $summaryPath) -ne "$($plan.source_summary_sha256)") {
  Add-ThreadxHandoffCheckError 'source_summary_sha256 mismatch'
} else {
  $summary = Get-Content -Raw -LiteralPath $summaryPath | ConvertFrom-Json
  if ($summary.schema -ne 'lockwire.threadx-board-evidence-summary.v1') {
    Add-ThreadxHandoffCheckError 'source summary schema mismatch'
  }
  if ($summary.target -ne 'stm32-threadx') {
    Add-ThreadxHandoffCheckError 'source summary target mismatch'
  }
  if ([bool]$summary.live_evidence_present) {
    Add-ThreadxHandoffCheckError 'source summary must not claim live evidence'
  }
  if ("$($summary.summary_digest)" -ne "$($plan.source_summary_digest)") {
    Add-ThreadxHandoffCheckError 'source_summary_digest mismatch'
  }
}

$commands = @($plan.commands)
if ($commands.Count -ne 3) {
  Add-ThreadxHandoffCheckError 'handoff must contain exactly three commands'
} else {
  Test-ThreadxHandoffScriptCommand $commands[0] 'threadx board evidence summary template' 'scripts\threadx-board-evidence-summary-template.ps1' $false
  Test-ThreadxHandoffScriptCommand $commands[1] 'threadx blocked board evidence summary checker' 'scripts\check-threadx-board-evidence-summary.ps1' $false
  Test-ThreadxHandoffScriptCommand $commands[2] 'threadx complete board evidence summary checker' 'scripts\check-threadx-board-evidence-summary.ps1' $true
  if (-not (Test-ThreadxHandoffArg $commands[0] '-Check')) {
    Add-ThreadxHandoffCheckError 'template command must include -Check'
  }
  if (-not (Test-ThreadxHandoffArg $commands[1] '-RequireBlockedPlan')) {
    Add-ThreadxHandoffCheckError 'blocked checker command must include -RequireBlockedPlan'
  }
  if (-not (Test-ThreadxHandoffArg $commands[1] '-RequireNoLiveEvidence')) {
    Add-ThreadxHandoffCheckError 'blocked checker command must include -RequireNoLiveEvidence'
  }
  if (-not (Test-ThreadxHandoffArg $commands[2] '-RequireCompleteEvidence')) {
    Add-ThreadxHandoffCheckError 'complete checker command must include -RequireCompleteEvidence'
  }
}

$checks = @($plan.checks)
if ($checks.Count -ne 2) {
  Add-ThreadxHandoffCheckError 'handoff must record exactly two no-live checks'
} else {
  foreach ($check in $checks) {
    if ([int]$check.exit_code -ne 0) {
      Add-ThreadxHandoffCheckError "check '$($check.name)' exit_code must be 0"
    }
    $stdoutPath = Test-ThreadxHandoffLoggedFile $check 'stdout' $true
    $null = Test-ThreadxHandoffLoggedFile $check 'stderr' $true
    if ($stdoutPath -ne '') {
      $stdout = Get-Content -Raw -LiteralPath $stdoutPath
      if ($check.name -match 'checker' -and $stdout -notmatch 'threadx_board_evidence_summary_check=PASS') {
        Add-ThreadxHandoffCheckError "check '$($check.name)' stdout must include summary checker PASS"
      }
    }
  }
}

$artifacts = @($plan.artifacts)
foreach ($label in @(
  'threadx board evidence summary',
  'threadx handoff commands text',
  'template stdout',
  'template stderr',
  'blocked checker stdout',
  'blocked checker stderr'
)) {
  Test-ThreadxHandoffArtifact (Get-ThreadxHandoffArtifact $artifacts $label)
}

$digestText = @(
  'schema=lockwire.threadx-board-evidence-handoff.v1',
  'target=stm32-threadx',
  "status=$($plan.status)",
  "board_id=$($plan.board_id)",
  "summary_sha256=$($plan.source_summary_sha256)",
  "summary_digest=$($plan.source_summary_digest)",
  "commands_sha256=$($plan.commands_text_sha256)",
  "template_stdout_sha256=$($checks[0].stdout_sha256)",
  "blocked_check_stdout_sha256=$($checks[1].stdout_sha256)"
) -join "`n"
if ((Get-ThreadxHandoffCheckStringHash $digestText) -ne "$($plan.plan_digest)") {
  Add-ThreadxHandoffCheckError 'plan_digest mismatch'
}

if (Test-Path -LiteralPath $summaryPath) {
  $summaryChecker = Join-Path $RootDir 'scripts\check-threadx-board-evidence-summary.ps1'
  if (-not (Test-Path -LiteralPath $summaryChecker)) {
    Add-ThreadxHandoffCheckError "summary checker not found: $summaryChecker"
  } else {
    & powershell -ExecutionPolicy Bypass -File $summaryChecker -SummaryPath $summaryPath -RequireBlockedPlan -RequireNoLiveEvidence | Out-Null
    if ($LASTEXITCODE -ne 0) {
      Add-ThreadxHandoffCheckError 'source summary failed blocked/no-live checker'
    }
  }
}

if ($script:Errors.Count -gt 0) {
  Write-Output 'threadx_board_evidence_handoff_check=FAIL'
  foreach ($err in $script:Errors) {
    Write-Output "error=$err"
  }
  exit 1
}

Write-Output 'threadx_board_evidence_handoff_check=PASS'
Write-Output "target=$($plan.target)"
Write-Output "status=$($plan.status)"
Write-Output "board_id=$($plan.board_id)"
Write-Output "digest=$($plan.plan_digest)"
