# PostToolUse nudge after edits.
# Reads the CC tool-use JSON from stdin; only nudges when the edited path is code,
# package metadata, or TASKS.md, so docs-only edits stay quiet. Stdout is fed back
# to the model as context.
$ErrorActionPreference = 'SilentlyContinue'

$stdin = [Console]::In.ReadToEnd()
$path = ''
if ($stdin) {
  try {
    $obj = $stdin | ConvertFrom-Json
    # CC PostToolUse payload: { tool_name, tool_input: { file_path, ... } }
    $path = $obj.tool_input.file_path
    if (-not $path) { $path = $obj.tool_input.path }
  } catch { }
}
if (-not $path) { return }

$isCode   = $path -match '\.(mbt|mbtx|c|h)$' -or $path -match '(^|/)(moon\.pkg|moon\.mod)$'
$isTask   = $path -match '(^|/)TASKS\.md$'
if (-not ($isCode -or $isTask)) { return }

Write-Output "Edited $path. Before handoff: run the audit-checklist skill if behavior changed, run relevant validation (moon check / moon test / moon info / moon fmt), and update profinet_master/TASKS.md plus affected docs/checklists, or explicitly state why no backfill is needed."
