param(
  [Parameter(Mandatory = $true)]
  [string]$PlanPath,

  [ValidateSet('', 'windows-npcap', 'linux-raw', 'stm32-threadx')]
  [string]$Target = '',
  [switch]$RequireNoLiveExecution,
  [switch]$RequireHostCommands,
  [switch]$RequireBlockedEmbedded
)

$ErrorActionPreference = 'Stop'
$script:Errors = @()

function Add-TargetPlanError([string]$Message) {
  $script:Errors += $Message
}

function Get-TargetPlanSha256Bytes([byte[]]$Bytes) {
  $sha = [System.Security.Cryptography.SHA256]::Create()
  try {
    $digest = $sha.ComputeHash($Bytes)
    return (($digest | ForEach-Object { $_.ToString('x2') }) -join '')
  } finally {
    $sha.Dispose()
  }
}

function Get-TargetPlanStringHash([string]$Text) {
  return Get-TargetPlanSha256Bytes ([System.Text.Encoding]::UTF8.GetBytes($Text))
}

function Get-TargetPlanFileHash([string]$Path) {
  if ([string]::IsNullOrWhiteSpace($Path) -or -not (Test-Path -LiteralPath $Path)) {
    return $null
  }
  $bytes = [System.IO.File]::ReadAllBytes((Resolve-Path -LiteralPath $Path).ProviderPath)
  return Get-TargetPlanSha256Bytes $bytes
}

function Resolve-TargetPlanPath([string]$Path, [string]$BaseDir) {
  if ([string]::IsNullOrWhiteSpace($Path)) {
    return ''
  }
  if ([System.IO.Path]::IsPathRooted($Path)) {
    return $Path
  }
  return Join-Path $BaseDir $Path
}

function Get-TargetPlanCommandArgs([object]$Command) {
  return @($Command.args | ForEach-Object { "$_" })
}

function Get-TargetPlanArgValue([object]$Command, [string]$Arg) {
  $args = @(Get-TargetPlanCommandArgs $Command)
  for ($i = 0; $i -lt $args.Count - 1; $i += 1) {
    if ($args[$i] -eq $Arg) {
      return $args[$i + 1]
    }
  }
  return ''
}

function Test-TargetPlanArg([object]$Command, [string]$Arg) {
  return @(Get-TargetPlanCommandArgs $Command | Where-Object { $_ -eq $Arg }).Count -ne 0
}

function Test-TargetPlanCommandShape(
  [object]$Command,
  [string]$ExpectedName,
  [string]$ExpectedFile,
  [string]$ExpectedAdapter,
  [bool]$ExpectedMayOpen
) {
  if ($null -eq $Command) {
    Add-TargetPlanError "command '$ExpectedName' is missing"
    return
  }
  if ("$($Command.name)" -ne $ExpectedName) {
    Add-TargetPlanError "command name must be '$ExpectedName'"
  }
  if ([bool]$Command.executes_now) {
    Add-TargetPlanError "command '$ExpectedName' must not execute during generation"
  }
  if ([bool]$Command.may_open_nic_when_run -ne $ExpectedMayOpen) {
    Add-TargetPlanError "command '$ExpectedName' may_open_nic_when_run mismatch"
  }
  if ((Get-TargetPlanArgValue $Command '-File') -ne $ExpectedFile) {
    Add-TargetPlanError "command '$ExpectedName' -File must be $ExpectedFile"
  }
  if ($ExpectedAdapter -ne '' -and (Get-TargetPlanArgValue $Command '-Adapter') -ne $ExpectedAdapter) {
    Add-TargetPlanError "command '$ExpectedName' -Adapter must be $ExpectedAdapter"
  }
  foreach ($dangerous in @('-Command', '-EncodedCommand', '-NoExit')) {
    if (Test-TargetPlanArg $Command $dangerous) {
      Add-TargetPlanError "command '$ExpectedName' must not include $dangerous"
    }
  }
}

if (-not (Test-Path -LiteralPath $PlanPath)) {
  throw "target handoff plan not found: $PlanPath"
}

$resolvedPlanPath = (Resolve-Path -LiteralPath $PlanPath).ProviderPath
$plan = Get-Content -Raw -LiteralPath $resolvedPlanPath | ConvertFrom-Json
$workspaceRoot = if ($plan.workspace_root -and "$($plan.workspace_root)" -ne '') { "$($plan.workspace_root)" } else { (Get-Location).ProviderPath }
if (Test-Path -LiteralPath $workspaceRoot) {
  $workspaceRoot = (Resolve-Path -LiteralPath $workspaceRoot).ProviderPath
}

if ($plan.schema -ne 'lockwire.link-readiness-handoff-target.v1') {
  Add-TargetPlanError 'schema must be lockwire.link-readiness-handoff-target.v1'
}
if ($Target -ne '' -and "$($plan.target)" -ne $Target) {
  Add-TargetPlanError "target must be $Target"
}
if ("$($plan.target)" -notin @('windows-npcap', 'linux-raw', 'stm32-threadx')) {
  Add-TargetPlanError 'target is not recognized'
}
if ("$($plan.status)" -notin @('needs-interface', 'ready', 'blocked')) {
  Add-TargetPlanError 'status must be needs-interface, ready, or blocked'
}
if ([bool]$plan.executes_live_io) {
  Add-TargetPlanError 'executes_live_io must be false'
}
if ([bool]$plan.may_open_device_now) {
  Add-TargetPlanError 'may_open_device_now must be false'
}
if ($RequireNoLiveExecution -and ([bool]$plan.executes_live_io -or [bool]$plan.may_open_device_now)) {
  Add-TargetPlanError '-RequireNoLiveExecution requires no execution and no device open now'
}

$commandsTextPath = Resolve-TargetPlanPath "$($plan.commands_text_path)" $workspaceRoot
if (-not (Test-Path -LiteralPath $commandsTextPath)) {
  Add-TargetPlanError "commands text not found: $commandsTextPath"
} elseif ((Get-TargetPlanFileHash $commandsTextPath) -ne "$($plan.commands_text_sha256)") {
  Add-TargetPlanError 'commands_text_sha256 mismatch'
}

$digestText = @(
  "schema=lockwire.link-readiness-handoff-target.v1",
  "target=$($plan.target)",
  "target_id=$($plan.target_id)",
  "status=$($plan.status)",
  "adapter=$($plan.adapter)",
  "selected=$($plan.selected_interface)",
  "commands_sha256=$($plan.commands_text_sha256)",
  "blocked=$(@($plan.blocked_reasons) -join '|')"
) -join "`n"
if ((Get-TargetPlanStringHash $digestText) -ne "$($plan.plan_digest)") {
  Add-TargetPlanError 'plan_digest mismatch'
}

$commands = @($plan.commands)
$targetName = "$($plan.target)"
if ($targetName -eq 'windows-npcap' -or $targetName -eq 'linux-raw') {
  $expectedAdapter = if ($targetName -eq 'windows-npcap') { 'npcap' } else { 'raw-socket' }
  $expectedPlaceholder = if ($targetName -eq 'windows-npcap') { '<NPF_INTERFACE_NAME>' } else { '<RAW_SOCKET_INTERFACE_NAME>' }
  if ($plan.adapter -ne $expectedAdapter) {
    Add-TargetPlanError "adapter must be $expectedAdapter"
  }
  if ($plan.interface_placeholder -ne $expectedPlaceholder) {
    Add-TargetPlanError "interface_placeholder must be $expectedPlaceholder"
  }
  if ($RequireHostCommands -and $commands.Count -ne 4) {
    Add-TargetPlanError 'host target must contain exactly four commands'
  }
  if ($commands.Count -eq 4) {
    Test-TargetPlanCommandShape $commands[0] 'target no-live readiness gate' 'scripts\native-readiness-gate.ps1' $expectedAdapter $false
    Test-TargetPlanCommandShape $commands[1] 'target no-live evidence bundle' 'scripts\native-live-evidence-bundle.ps1' $expectedAdapter $false
    Test-TargetPlanCommandShape $commands[2] 'target guarded live execution' 'scripts\run-native-live-evidence-bundle.ps1' '' $true
    Test-TargetPlanCommandShape $commands[3] 'target guarded live summary checker' 'scripts\check-native-live-evidence-guarded-run.ps1' '' $false
    if (-not (Test-TargetPlanArg $commands[2] '-AllowLiveExecution')) {
      Add-TargetPlanError 'guarded live execution must include -AllowLiveExecution'
    }
    if (-not (Test-TargetPlanArg $commands[2] '-ConfirmInterfaceName')) {
      Add-TargetPlanError 'guarded live execution must include -ConfirmInterfaceName'
    }
    if (-not (Test-TargetPlanArg $commands[3] '-RequireExecutedLiveCommands')) {
      Add-TargetPlanError 'guarded summary checker must require executed live commands'
    }
  }
  foreach ($ref in @(
    'scripts\native-readiness-gate.ps1',
    'scripts\native-live-evidence-bundle.ps1',
    'scripts\run-native-live-evidence-bundle.ps1',
    'scripts\check-native-live-evidence-guarded-run.ps1'
  )) {
    if (@($plan.existing_script_refs | Where-Object { "$_" -eq $ref }).Count -eq 0) {
      Add-TargetPlanError "existing_script_refs missing $ref"
    }
  }
}

if ($targetName -eq 'stm32-threadx') {
  if ($plan.status -ne 'blocked') {
    Add-TargetPlanError 'stm32-threadx status must be blocked'
  }
  if ($commands.Count -ne 0) {
    Add-TargetPlanError 'stm32-threadx must not generate live commands'
  }
  $reasonText = (@($plan.blocked_reasons) -join ' ')
  foreach ($required in @('BSP', 'board', 'ThreadX')) {
    if ($reasonText -notmatch $required) {
      Add-TargetPlanError "stm32-threadx blocked_reasons must mention $required"
    }
  }
  if ($RequireBlockedEmbedded -and $plan.status -ne 'blocked') {
    Add-TargetPlanError '-RequireBlockedEmbedded requires status=blocked'
  }
}

if ($script:Errors.Count -gt 0) {
  Write-Output 'link_readiness_handoff_target_check=FAIL'
  foreach ($err in $script:Errors) {
    Write-Output "error=$err"
  }
  exit 1
}

Write-Output 'link_readiness_handoff_target_check=PASS'
Write-Output "target=$($plan.target)"
Write-Output "status=$($plan.status)"
Write-Output "digest=$($plan.plan_digest)"
