# Stop guard for Claude Code (advisory).
#
# Emits a plain-text reminder to stdout when project files changed but the last
# assistant message did not address task backfill / audit / validation. CC feeds
# non-JSON stdout back to the model as context and still allows Stop, so this
# nudges without creating a block loop. We deliberately do NOT use decision:block
# here: the final-message check relies on reading the transcript JSONL, whose
# live structure is not always parseable, and a hard block on an unreliable
# signal blocks legitimate completion. PostToolUse already nudges on every edit;
# this is the at-Stop reminder, not a gate.
$ErrorActionPreference = 'SilentlyContinue'

# --- read CC Stop event from stdin ---
$stdin = [Console]::In.ReadToEnd()
$hookEvent = $null
if ($stdin) { try { $hookEvent = $stdin | ConvertFrom-Json } catch { } }

# --- locate repo root and changed paths ---
$root = $env:CLAUDE_PROJECT_DIR
if (-not $root) { $root = (git rev-parse --show-toplevel) }
if (-not $root) { return }
$status = git -C $root status --porcelain
$paths = @()
foreach ($line in $status) {
  if (-not $line) { continue }
  $raw = if ($line.Length -gt 3) { $line.Substring(3) } else { $line }
  $raw = $raw.Trim()
  if ($raw -match ' -> ') { $raw = ($raw -split ' -> ')[-1] }
  $p = $raw.Trim() -replace '\\', '/'
  if ($p) { $paths += $p }
}
if ($paths.Count -eq 0) { return }

# --- extract last assistant message text from the transcript JSONL ---
$lastMsg = ''
$tp = $hookEvent.transcript_path
if ($tp -and (Test-Path $tp)) {
  $raw = Get-Content $tp -Raw
  $lines = @($raw -split "`n")
  for ($i = $lines.Count - 1; $i -ge 0; $i--) {
    $line = $lines[$i].Trim()
    if (-not $line) { continue }
    $o = $null
    try { $o = $line | ConvertFrom-Json } catch { continue }
    if (-not $o) { continue }
    if ($o.type -ne 'assistant') { continue }
    $content = $o.message.content
    if ($content -is [string]) { $lastMsg = $content; break }
    $texts = @()
    foreach ($c in $content) { if ($c.text) { $texts += $c.text } }
    if ($texts.Count -gt 0) { $lastMsg = $texts -join ' '; break }
  }
}

# If we could not read the final message, do not raise a reminder we cannot
# substantiate — silently allow Stop.
if ($lastMsg -eq '') { return }

$msgLower = $lastMsg.ToLower()

$taskMarkers       = @('tasks.md', 'tasks.md not needed', 'no task backfill needed', 'task backfill not needed', '无需回填', '无需更新任务', '任务清单无需')
$auditMarkers      = @('audit', '审计', 'reviewed', 'pass', 'fail')
$validationMarkers = @('moon check', 'moon test', 'git diff --check', 'validation', '验证', '未运行')

function ContainsAny([string]$text, [string[]]$list) {
  foreach ($m in $list) { if ($text.Contains($m)) { return $true } }
  return $false
}

$hasTaskChange = $false
foreach ($p in $paths) { if ($p -match '(^|/)TASKS\.md$') { $hasTaskChange = $true; break } }

$reminders = @()

$taskExplained = $hasTaskChange -or (ContainsAny $msgLower $taskMarkers)
if (-not $taskExplained) {
  $reminders += 'TASKS.md/docs not updated and the final message did not say backfill is unnecessary. Update profinet_master/TASKS.md/docs or state why no backfill is needed.'
}

$codeChanged = $false
foreach ($p in $paths) {
  if ($p -match '\.(mbt|mbtx|c|h)$' -or $p -match '(^|/)(moon\.pkg|moon\.mod)$') { $codeChanged = $true; break }
}

if ($codeChanged -and -not (ContainsAny $msgLower $auditMarkers)) {
  $reminders += 'Code files changed but the final message does not mention audit/review. Run or summarize the audit-checklist skill before stopping.'
}
if ($codeChanged -and -not (ContainsAny $msgLower $validationMarkers)) {
  $reminders += 'Code files changed but the final message does not mention validation. Run relevant validation (moon check / moon test) or report why it was not run.'
}

if ($reminders.Count -gt 0) {
  Write-Output ('Stop reminder: ' + ($reminders -join ' '))
}
# Always allow Stop (exit 0, no decision:block).
