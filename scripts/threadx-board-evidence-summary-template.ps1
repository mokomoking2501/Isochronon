param(
  [string]$OutDir = '_build\lockwire-threadx-board-evidence',
  [string]$SummaryPath = '',
  [string]$BoardId = '<STM32_THREADX_BOARD_ID>',
  [switch]$Check
)

$ErrorActionPreference = 'Stop'

$script:ExpectedRequirements = @(
  [pscustomobject]@{ id = 'threadx.evidence.bsp-profile'; kind = 'bsp-profile'; hook_id = ''; artifact_slot = 'board.bsp-profile.json'; checker_id = 'check-threadx-bsp-profile'; requires_threadx_build = $false; requires_external_oracle = $false; blocked_reason = 'missing selected board, toolchain, BSP symbol map, and memory/DMA placement profile' },
  [pscustomobject]@{ id = 'threadx.evidence.threadx-build'; kind = 'threadx-build'; hook_id = ''; artifact_slot = 'board.threadx-build-log.txt'; checker_id = 'check-threadx-build-log'; requires_threadx_build = $true; requires_external_oracle = $false; blocked_reason = 'missing ThreadX/NetX/EIDE or equivalent cross-build log and link map' },
  [pscustomobject]@{ id = 'threadx.evidence.clock-calibration'; kind = 'clock-calibration'; hook_id = 'threadx.hook.clock'; artifact_slot = 'board.clock-calibration.json'; checker_id = 'check-threadx-clock-calibration'; requires_threadx_build = $true; requires_external_oracle = $true; blocked_reason = 'missing hardware counter, compare interrupt, delta_probe, or SYNC0/scope calibration evidence' },
  [pscustomobject]@{ id = 'threadx.evidence.irq-dispatch'; kind = 'irq-dispatch'; hook_id = 'threadx.hook.irq'; artifact_slot = 'board.irq-dispatch-log.txt'; checker_id = 'check-threadx-irq-dispatch'; requires_threadx_build = $true; requires_external_oracle = $false; blocked_reason = 'missing IRQ bind/dispatch/cleanup board log' },
  [pscustomobject]@{ id = 'threadx.evidence.dma-region'; kind = 'dma-region'; hook_id = 'threadx.hook.dma'; artifact_slot = 'board.dma-region-map.txt'; checker_id = 'check-threadx-dma-region'; requires_threadx_build = $true; requires_external_oracle = $false; blocked_reason = 'missing link map or runtime dump proving DMA buffers are in a usable SRAM/non-cache-hazard region' },
  [pscustomobject]@{ id = 'threadx.evidence.mac-smoke'; kind = 'mac-smoke'; hook_id = 'threadx.hook.mac'; artifact_slot = 'board.mac-smoke-trace.bin'; checker_id = 'check-threadx-mac-smoke'; requires_threadx_build = $true; requires_external_oracle = $true; blocked_reason = 'missing MAC/NetX link-up, rx/tx counters, frame echo, or external capture evidence' },
  [pscustomobject]@{ id = 'threadx.evidence.canfd-smoke'; kind = 'can-fd-smoke'; hook_id = 'threadx.hook.canfd'; artifact_slot = 'board.canfd-smoke-trace.bin'; checker_id = 'check-threadx-canfd-smoke'; requires_threadx_build = $true; requires_external_oracle = $true; blocked_reason = 'missing CAN-FD controller init, tx/rx, error counter, or external CAN oracle evidence' },
  [pscustomobject]@{ id = 'threadx.evidence.uart-rs485-smoke'; kind = 'uart-smoke'; hook_id = 'threadx.hook.uart'; artifact_slot = 'board.uart-rs485-smoke-log.txt'; checker_id = 'check-threadx-uart-rs485-smoke'; requires_threadx_build = $true; requires_external_oracle = $true; blocked_reason = 'missing UART/RS-485 idle frame, echo filter, RTU queue, or external serial oracle evidence' },
  [pscustomobject]@{ id = 'threadx.evidence.embedded-trace'; kind = 'embedded-trace'; hook_id = 'threadx.hook.frame_pool'; artifact_slot = 'board.lockwire-embedded-trace.isotrace'; checker_id = 'check-threadx-embedded-trace'; requires_threadx_build = $true; requires_external_oracle = $false; blocked_reason = 'missing board event artifact importable by Lockwire trace/replay' },
  [pscustomobject]@{ id = 'threadx.evidence.board-oracle'; kind = 'board-oracle'; hook_id = 'threadx.hook.frame_pool'; artifact_slot = 'board.evidence-summary.json'; checker_id = 'check-threadx-board-evidence-summary'; requires_threadx_build = $true; requires_external_oracle = $false; blocked_reason = 'missing board evidence summary that aggregates BSP/build/smoke/trace checker results' }
)

function Get-TemplateSha256Bytes([byte[]]$Bytes) {
  $sha = [System.Security.Cryptography.SHA256]::Create()
  try {
    $digest = $sha.ComputeHash($Bytes)
    return (($digest | ForEach-Object { $_.ToString('x2') }) -join '')
  } finally {
    $sha.Dispose()
  }
}

function Get-TemplateStringHash([string]$Text) {
  return Get-TemplateSha256Bytes ([System.Text.Encoding]::UTF8.GetBytes($Text))
}

function Get-TemplateDigest([object]$Summary) {
  $lines = @(
    "schema=$($Summary.schema)",
    "target=$($Summary.target)",
    "board_id=$($Summary.board_id)",
    "live_evidence_present=$([bool]$Summary.live_evidence_present)"
  )
  foreach ($item in $Summary.requirements) {
    $lines += "$($item.id)|$($item.status)|$($item.artifact_sha256)|$([bool]$item.live_evidence_present)"
  }
  return Get-TemplateStringHash ($lines -join "`n")
}

if ($SummaryPath -eq '') {
  $SummaryPath = Join-Path $OutDir 'board.evidence-summary.json'
}

$summaryDir = Split-Path -Parent $SummaryPath
if ($summaryDir -eq '') {
  $summaryDir = '.'
}
if (-not (Test-Path -LiteralPath $summaryDir)) {
  New-Item -ItemType Directory -Path $summaryDir | Out-Null
}

$requirements = @($script:ExpectedRequirements | ForEach-Object {
  [pscustomobject]@{
    id = $_.id
    kind = $_.kind
    hook_id = $_.hook_id
    artifact_slot = $_.artifact_slot
    checker_id = $_.checker_id
    requires_board = $true
    requires_threadx_build = $_.requires_threadx_build
    requires_external_oracle = $_.requires_external_oracle
    status = 'blocked'
    blocked_reason = $_.blocked_reason
    artifact_path = ''
    artifact_sha256 = ''
    live_evidence_present = $false
  }
})

$summary = [pscustomobject]@{
  schema = 'lockwire.threadx-board-evidence-summary.v1'
  target = 'stm32-threadx'
  board_id = $BoardId
  live_evidence_present = $false
  requirement_count = $requirements.Count
  blocked_count = $requirements.Count
  present_count = 0
  live_evidence_present_count = 0
  requirements = $requirements
  summary_digest = ''
}
$summary.summary_digest = Get-TemplateDigest $summary

$resolvedSummaryPath = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($SummaryPath)
$summary | ConvertTo-Json -Depth 8 | Set-Content -LiteralPath $resolvedSummaryPath -Encoding utf8

Write-Output 'threadx_board_evidence_summary_template=PASS'
Write-Output "summary_path=$resolvedSummaryPath"
Write-Output "board_id=$BoardId"
Write-Output "requirement_count=$($requirements.Count)"
Write-Output "summary_digest=$($summary.summary_digest)"

if ($Check) {
  $checkerPath = Join-Path $PSScriptRoot 'check-threadx-board-evidence-summary.ps1'
  if (-not (Test-Path -LiteralPath $checkerPath)) {
    throw "checker not found: $checkerPath"
  }
  & $checkerPath -SummaryPath $resolvedSummaryPath -RequireBlockedPlan -RequireNoLiveEvidence
}
