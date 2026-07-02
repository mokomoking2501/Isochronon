param(
  [Parameter(Mandatory = $true)]
  [string]$SummaryPath,

  [string]$RootDir = '',
  [switch]$RequireBlockedPlan,
  [switch]$RequireCompleteEvidence,
  [switch]$RequireNoLiveEvidence
)

$ErrorActionPreference = 'Stop'
$script:Errors = @()

$script:ExpectedRequirements = @(
  [pscustomobject]@{ id = 'threadx.evidence.bsp-profile'; kind = 'bsp-profile'; hook_id = ''; artifact_slot = 'board.bsp-profile.json'; checker_id = 'check-threadx-bsp-profile'; requires_threadx_build = $false; requires_external_oracle = $false },
  [pscustomobject]@{ id = 'threadx.evidence.threadx-build'; kind = 'threadx-build'; hook_id = ''; artifact_slot = 'board.threadx-build-log.txt'; checker_id = 'check-threadx-build-log'; requires_threadx_build = $true; requires_external_oracle = $false },
  [pscustomobject]@{ id = 'threadx.evidence.clock-calibration'; kind = 'clock-calibration'; hook_id = 'threadx.hook.clock'; artifact_slot = 'board.clock-calibration.json'; checker_id = 'check-threadx-clock-calibration'; requires_threadx_build = $true; requires_external_oracle = $true },
  [pscustomobject]@{ id = 'threadx.evidence.irq-dispatch'; kind = 'irq-dispatch'; hook_id = 'threadx.hook.irq'; artifact_slot = 'board.irq-dispatch-log.txt'; checker_id = 'check-threadx-irq-dispatch'; requires_threadx_build = $true; requires_external_oracle = $false },
  [pscustomobject]@{ id = 'threadx.evidence.dma-region'; kind = 'dma-region'; hook_id = 'threadx.hook.dma'; artifact_slot = 'board.dma-region-map.txt'; checker_id = 'check-threadx-dma-region'; requires_threadx_build = $true; requires_external_oracle = $false },
  [pscustomobject]@{ id = 'threadx.evidence.mac-smoke'; kind = 'mac-smoke'; hook_id = 'threadx.hook.mac'; artifact_slot = 'board.mac-smoke-trace.bin'; checker_id = 'check-threadx-mac-smoke'; requires_threadx_build = $true; requires_external_oracle = $true },
  [pscustomobject]@{ id = 'threadx.evidence.canfd-smoke'; kind = 'can-fd-smoke'; hook_id = 'threadx.hook.canfd'; artifact_slot = 'board.canfd-smoke-trace.bin'; checker_id = 'check-threadx-canfd-smoke'; requires_threadx_build = $true; requires_external_oracle = $true },
  [pscustomobject]@{ id = 'threadx.evidence.uart-rs485-smoke'; kind = 'uart-smoke'; hook_id = 'threadx.hook.uart'; artifact_slot = 'board.uart-rs485-smoke-log.txt'; checker_id = 'check-threadx-uart-rs485-smoke'; requires_threadx_build = $true; requires_external_oracle = $true },
  [pscustomobject]@{ id = 'threadx.evidence.embedded-trace'; kind = 'embedded-trace'; hook_id = 'threadx.hook.frame_pool'; artifact_slot = 'board.lockwire-embedded-trace.isotrace'; checker_id = 'check-threadx-embedded-trace'; requires_threadx_build = $true; requires_external_oracle = $false },
  [pscustomobject]@{ id = 'threadx.evidence.board-oracle'; kind = 'board-oracle'; hook_id = 'threadx.hook.frame_pool'; artifact_slot = 'board.evidence-summary.json'; checker_id = 'check-threadx-board-evidence-summary'; requires_threadx_build = $true; requires_external_oracle = $false }
)

function Add-BoardEvidenceError([string]$Message) {
  $script:Errors += $Message
}

function Test-BoardEvidenceProperty([object]$Object, [string]$Name) {
  return ($null -ne $Object) -and ($null -ne $Object.PSObject.Properties[$Name])
}

function Require-BoardEvidenceString([object]$Value, [string]$Field) {
  if ($null -eq $Value -or "$Value" -eq '') {
    Add-BoardEvidenceError "$Field is required"
  }
}

function Get-BoardEvidenceSha256Bytes([byte[]]$Bytes) {
  $sha = [System.Security.Cryptography.SHA256]::Create()
  try {
    $digest = $sha.ComputeHash($Bytes)
    return (($digest | ForEach-Object { $_.ToString('x2') }) -join '')
  } finally {
    $sha.Dispose()
  }
}

function Get-BoardEvidenceStringHash([string]$Text) {
  return Get-BoardEvidenceSha256Bytes ([System.Text.Encoding]::UTF8.GetBytes($Text))
}

function Get-BoardEvidenceFileHash([string]$Path) {
  if (-not (Test-Path -LiteralPath $Path)) {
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

function Resolve-BoardEvidencePath([string]$Path, [string]$BaseDir) {
  if ([string]::IsNullOrWhiteSpace($Path)) {
    return ''
  }
  if ([System.IO.Path]::IsPathRooted($Path)) {
    return $Path
  }
  return Join-Path $BaseDir $Path
}

function Get-BoardEvidenceDigest([object]$Summary, [hashtable]$ItemsById) {
  $lines = @(
    "schema=$($Summary.schema)",
    "target=$($Summary.target)",
    "board_id=$($Summary.board_id)",
    "live_evidence_present=$([bool]$Summary.live_evidence_present)"
  )
  foreach ($expected in $script:ExpectedRequirements) {
    $item = $ItemsById[$expected.id]
    if ($null -eq $item) {
      $lines += "$($expected.id)|missing||"
      continue
    }
    $lines += "$($expected.id)|$($item.status)|$($item.artifact_sha256)|$([bool]$item.live_evidence_present)"
  }
  return Get-BoardEvidenceStringHash ($lines -join "`n")
}

if ($RequireBlockedPlan -and $RequireCompleteEvidence) {
  throw '-RequireBlockedPlan and -RequireCompleteEvidence are mutually exclusive'
}
if ($RequireCompleteEvidence -and $RequireNoLiveEvidence) {
  throw '-RequireCompleteEvidence and -RequireNoLiveEvidence are mutually exclusive'
}
if (-not (Test-Path -LiteralPath $SummaryPath)) {
  throw "threadx board evidence summary not found: $SummaryPath"
}

$resolvedSummaryPath = (Resolve-Path -LiteralPath $SummaryPath).ProviderPath
if ($RootDir -eq '') {
  $RootDir = Split-Path -Parent $resolvedSummaryPath
}
if (Test-Path -LiteralPath $RootDir) {
  $RootDir = (Resolve-Path -LiteralPath $RootDir).ProviderPath
}

$summary = Get-Content -Raw -LiteralPath $resolvedSummaryPath | ConvertFrom-Json

if ($summary.schema -ne 'lockwire.threadx-board-evidence-summary.v1') {
  Add-BoardEvidenceError 'schema must be lockwire.threadx-board-evidence-summary.v1'
}
if ($summary.target -ne 'stm32-threadx') {
  Add-BoardEvidenceError 'target must be stm32-threadx'
}
Require-BoardEvidenceString $summary.board_id 'board_id'
if (-not (Test-BoardEvidenceProperty $summary 'live_evidence_present')) {
  Add-BoardEvidenceError 'live_evidence_present is required'
}
if ($RequireNoLiveEvidence -and [bool]$summary.live_evidence_present) {
  Add-BoardEvidenceError '-RequireNoLiveEvidence requires summary.live_evidence_present=false'
}
if ($RequireCompleteEvidence -and (-not [bool]$summary.live_evidence_present)) {
  Add-BoardEvidenceError '-RequireCompleteEvidence requires summary.live_evidence_present=true'
}

$requirements = @($summary.requirements)
if ($requirements.Count -ne $script:ExpectedRequirements.Count) {
  Add-BoardEvidenceError "requirements count must be $($script:ExpectedRequirements.Count)"
}

$expectedById = @{}
foreach ($expected in $script:ExpectedRequirements) {
  $expectedById[$expected.id] = $expected
}

$itemsById = @{}
foreach ($item in $requirements) {
  Require-BoardEvidenceString $item.id 'requirement.id'
  $id = "$($item.id)"
  if ($itemsById.ContainsKey($id)) {
    Add-BoardEvidenceError "duplicate requirement id: $id"
  } else {
    $itemsById[$id] = $item
  }
  if (-not $expectedById.ContainsKey($id)) {
    Add-BoardEvidenceError "unexpected requirement id: $id"
  }
}

$blockedCount = 0
$presentCount = 0
$liveRequirementCount = 0

foreach ($expected in $script:ExpectedRequirements) {
  $item = $itemsById[$expected.id]
  if ($null -eq $item) {
    Add-BoardEvidenceError "missing requirement id: $($expected.id)"
    continue
  }

  if ("$($item.kind)" -ne $expected.kind) {
    Add-BoardEvidenceError "$($expected.id).kind must be $($expected.kind)"
  }
  if ("$($item.hook_id)" -ne $expected.hook_id) {
    Add-BoardEvidenceError "$($expected.id).hook_id must be $($expected.hook_id)"
  }
  if ("$($item.artifact_slot)" -ne $expected.artifact_slot) {
    Add-BoardEvidenceError "$($expected.id).artifact_slot must be $($expected.artifact_slot)"
  }
  if ("$($item.checker_id)" -ne $expected.checker_id) {
    Add-BoardEvidenceError "$($expected.id).checker_id must be $($expected.checker_id)"
  }
  if (-not [bool]$item.requires_board) {
    Add-BoardEvidenceError "$($expected.id).requires_board must be true"
  }
  if ([bool]$item.requires_threadx_build -ne [bool]$expected.requires_threadx_build) {
    Add-BoardEvidenceError "$($expected.id).requires_threadx_build mismatch"
  }
  if ([bool]$item.requires_external_oracle -ne [bool]$expected.requires_external_oracle) {
    Add-BoardEvidenceError "$($expected.id).requires_external_oracle mismatch"
  }
  if (-not (Test-BoardEvidenceProperty $item 'live_evidence_present')) {
    Add-BoardEvidenceError "$($expected.id).live_evidence_present is required"
  }
  if ([bool]$item.live_evidence_present) {
    $liveRequirementCount += 1
  }
  if ($RequireNoLiveEvidence -and [bool]$item.live_evidence_present) {
    Add-BoardEvidenceError "$($expected.id).live_evidence_present must be false"
  }

  $status = "$($item.status)"
  if ($status -notin @('blocked', 'present', 'missing', 'failed')) {
    Add-BoardEvidenceError "$($expected.id).status must be blocked, present, missing, or failed"
  }
  if ($status -eq 'blocked') {
    $blockedCount += 1
    Require-BoardEvidenceString $item.blocked_reason "$($expected.id).blocked_reason"
  }
  if ($status -eq 'present') {
    $presentCount += 1
    Require-BoardEvidenceString $item.artifact_path "$($expected.id).artifact_path"
    Require-BoardEvidenceString $item.artifact_sha256 "$($expected.id).artifact_sha256"
    $artifactPath = Resolve-BoardEvidencePath "$($item.artifact_path)" $RootDir
    if (-not (Test-Path -LiteralPath $artifactPath)) {
      Add-BoardEvidenceError "$($expected.id).artifact_path does not exist: $($item.artifact_path)"
    } else {
      $artifact = Get-Item -LiteralPath $artifactPath
      if ($artifact.Length -le 0) {
        Add-BoardEvidenceError "$($expected.id).artifact_path is empty"
      }
      $actualHash = Get-BoardEvidenceFileHash $artifactPath
      if ($actualHash -ne "$($item.artifact_sha256)") {
        Add-BoardEvidenceError "$($expected.id).artifact_sha256 mismatch"
      }
      if ((Test-BoardEvidenceProperty $item 'artifact_bytes') -and ([int64]$item.artifact_bytes -ne [int64]$artifact.Length)) {
        Add-BoardEvidenceError "$($expected.id).artifact_bytes mismatch"
      }
    }
  }
  if ($RequireBlockedPlan -and ($status -ne 'blocked')) {
    Add-BoardEvidenceError "$($expected.id).status must be blocked for -RequireBlockedPlan"
  }
  if ($RequireCompleteEvidence -and ($status -ne 'present')) {
    Add-BoardEvidenceError "$($expected.id).status must be present for -RequireCompleteEvidence"
  }
  if ($RequireCompleteEvidence -and (-not [bool]$item.live_evidence_present)) {
    Add-BoardEvidenceError "$($expected.id).live_evidence_present must be true for -RequireCompleteEvidence"
  }
}

$computedDigest = Get-BoardEvidenceDigest $summary $itemsById
if ((Test-BoardEvidenceProperty $summary 'summary_digest') -and ("$($summary.summary_digest)" -ne '') -and ("$($summary.summary_digest)" -ne $computedDigest)) {
  Add-BoardEvidenceError 'summary_digest mismatch'
}
if ((Test-BoardEvidenceProperty $summary 'requirement_count') -and ([int]$summary.requirement_count -ne $script:ExpectedRequirements.Count)) {
  Add-BoardEvidenceError "requirement_count must be $($script:ExpectedRequirements.Count)"
}
if ((Test-BoardEvidenceProperty $summary 'blocked_count') -and ([int]$summary.blocked_count -ne $blockedCount)) {
  Add-BoardEvidenceError 'blocked_count mismatch'
}
if ((Test-BoardEvidenceProperty $summary 'present_count') -and ([int]$summary.present_count -ne $presentCount)) {
  Add-BoardEvidenceError 'present_count mismatch'
}
if ((Test-BoardEvidenceProperty $summary 'live_evidence_present_count') -and ([int]$summary.live_evidence_present_count -ne $liveRequirementCount)) {
  Add-BoardEvidenceError 'live_evidence_present_count mismatch'
}

if ($script:Errors.Count -gt 0) {
  Write-Output 'threadx_board_evidence_summary_check=FAIL'
  foreach ($err in $script:Errors) {
    Write-Output "error=$err"
  }
  exit 1
}

Write-Output 'threadx_board_evidence_summary_check=PASS'
Write-Output "target=$($summary.target)"
Write-Output "board_id=$($summary.board_id)"
Write-Output "requirement_count=$($requirements.Count)"
Write-Output "blocked_count=$blockedCount"
Write-Output "present_count=$presentCount"
Write-Output "live_evidence_present_count=$liveRequirementCount"
Write-Output "digest=$computedDigest"
