# SessionStart guardrail for Claude Code.
# Stdout JSON with hookSpecificOutput.additionalContext is injected as session context.
# See .claude/skills/dev-loop/SKILL.md for the workflow this nudges toward.
$ErrorActionPreference = 'SilentlyContinue'

$msg = "Project workflow guardrails are active. For implementation work under profinet_master/, read profinet_master/TASKS.md first, run the dev-loop skill (research -> implement -> audit -> validate -> backfill), and do not mark work Done without audit and task/checklist evidence."

@{ hookSpecificOutput = @{ hookEventName = 'SessionStart'; additionalContext = $msg } } | ConvertTo-Json -Compress -Depth 5
