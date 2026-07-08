param(
  [Parameter(Mandatory = $true)]
  [string]$ManifestPath,

  [string]$RootDir = '',
  [switch]$RequireNoLiveExecution,
  [switch]$RequireBothProviders,
  [switch]$RequireEvidenceSlots
)

# D77b thinned: keeps only external actions — read the manifest and the
# referenced stdout/stderr/commands-text/artifact files, compute their
# SHA256/bytes/lines, recompute the manifest_digest SHA256, and write a facts
# JSON. Schema/status/no-live/count/boundary/provider-policy/handoff-policy/
# digest-source/cross-file-fact/file-fact correctness is delegated to the
# MoonBit oracle via `fieldbus_core/cmd/main oracle-check`. That entry is hosted
# in fieldbus_core (not lockwire/test/cmd/main) because the manifest oracle
# lives in fieldbus_core/provider_handoff_evidence, which imports lockwire;
# routing through lockwire would invert the dependency boundary. The -Require*
# switches are retained for CLI compatibility — the oracle enforces both
# providers / no-live / evidence-slots unconditionally (its intended contract).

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
    return ''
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
    return [int64]0
  }
  return [int64](Get-Item -LiteralPath $Path).Length
}

function Read-ProviderHarnessManifestCheckLines([string]$Path) {
  if ([string]::IsNullOrWhiteSpace($Path) -or -not (Test-Path -LiteralPath $Path)) {
    return @()
  }
  $text = Get-Content -Raw -LiteralPath $Path
  return @($text -split "`r?`n" | Where-Object { $_ -ne '' })
}

function Test-ProviderHarnessManifestPathPresent([string]$Path) {
  (-not [string]::IsNullOrWhiteSpace($Path)) -and (Test-Path -LiteralPath $Path)
}

function New-ProviderHarnessManifestFileFact([string]$Label, [string]$Path) {
  [ordered]@{
    label   = $Label
    path    = "$Path"
    present = [bool](Test-ProviderHarnessManifestPathPresent $Path)
    bytes   = [int64](Get-ProviderHarnessManifestCheckFileBytes $Path)
    sha256  = Get-ProviderHarnessManifestCheckFileHash $Path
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

$command = $manifest.command
$stdoutPath = Resolve-ProviderHarnessManifestCheckPath "$($command.stdout_path)" $RootDir
$stderrPath = Resolve-ProviderHarnessManifestCheckPath "$($command.stderr_path)" $RootDir
$commandsTextPath = Resolve-ProviderHarnessManifestCheckPath "$($manifest.commands_text_path)" $RootDir

$stdoutLines = Read-ProviderHarnessManifestCheckLines $stdoutPath
$stderrLines = Read-ProviderHarnessManifestCheckLines $stderrPath
# commands_text carries `#` comment headers (the generator + verification kit
# convention); the oracle's commands_text_lines fact is the command line(s)
# only, so strip comment lines before passing them.
$commandsTextLines = @(
  Read-ProviderHarnessManifestCheckLines $commandsTextPath |
    Where-Object { -not $_.StartsWith('#') }
)

$stdoutFact = [ordered]@{
  stream  = 'stdout'
  path    = "$stdoutPath"
  present = [bool](Test-ProviderHarnessManifestPathPresent $stdoutPath)
  bytes   = [int64](Get-ProviderHarnessManifestCheckFileBytes $stdoutPath)
  sha256  = Get-ProviderHarnessManifestCheckFileHash $stdoutPath
  lines   = @($stdoutLines)
}
$stderrFact = [ordered]@{
  stream  = 'stderr'
  path    = "$stderrPath"
  present = [bool](Test-ProviderHarnessManifestPathPresent $stderrPath)
  bytes   = [int64](Get-ProviderHarnessManifestCheckFileBytes $stderrPath)
  sha256  = Get-ProviderHarnessManifestCheckFileHash $stderrPath
  lines   = @($stderrLines)
}
$commandsTextFact = New-ProviderHarnessManifestFileFact 'commands-text' $commandsTextPath

$artifactFacts = @()
foreach ($artifact in @($manifest.artifacts)) {
  $artPath = Resolve-ProviderHarnessManifestCheckPath "$($artifact.path)" $RootDir
  $artifactFacts += , (New-ProviderHarnessManifestFileFact "$($artifact.label)" $artPath)
}

$facts = [ordered]@{
  commands_text_fact  = $commandsTextFact
  commands_text_lines = @($commandsTextLines)
  stdout_fact         = $stdoutFact
  stderr_fact         = $stderrFact
  artifact_facts      = @($artifactFacts)
}
$factsPath = Join-Path $env:TEMP ("provider-harness-manifest-facts-{0}.json" -f [System.Guid]::NewGuid().ToString('N'))
[System.IO.File]::WriteAllText(
  $factsPath,
  ($facts | ConvertTo-Json -Depth 8 -Compress),
  [System.Text.UTF8Encoding]::new($false))

# manifest_digest SHA256 recomputation stays in the execution layer: the oracle
# only validates the digest_source object shape and cross-file fact alignment.
$providers = @($manifest.providers)
$handoffs = @($manifest.handoffs)
$digestSource = [ordered]@{
  schema               = 'fieldbus_core.provider-harness-handoff-manifest.v1'
  provider_filter      = "$($manifest.provider_filter)"
  target               = "$($manifest.target)"
  provider_count       = [int]$manifest.provider_count
  handoff_count        = [int]$manifest.handoff_count
  evidence_slot_count  = [int]$manifest.evidence_slot_count
  stdout_sha256        = "$($command.stdout_sha256)"
  commands_text_sha256 = "$($manifest.commands_text_sha256)"
  provider_lines       = @($providers | ForEach-Object { "$($_.summary_line)" })
  handoff_lines        = @($handoffs | ForEach-Object { "$($_.line)" })
}
$expectedDigest = Get-ProviderHarnessManifestCheckStringHash ($digestSource | ConvertTo-Json -Depth 8 -Compress)
if ("$($manifest.manifest_digest)" -ne $expectedDigest) {
  Add-ProviderHarnessManifestCheckError 'manifest_digest mismatch'
}

$oracleArgs = @('run', 'fieldbus_core/cmd/main', '--target', 'native', '--',
  'oracle-check', '--oracle', 'provider-handoff-manifest',
  '--manifest-file', $resolvedManifestPath,
  '--facts-file', $factsPath)
try {
  $oracleOutput = & moon @oracleArgs 2>&1
  $oracleExitCode = $LASTEXITCODE
} finally {
  Remove-Item -LiteralPath $factsPath -Force -ErrorAction SilentlyContinue
}
foreach ($line in @($oracleOutput)) {
  Write-Output $line
}

Write-Output "provider_count=$($providers.Count)"
Write-Output "handoff_count=$($handoffs.Count)"
Write-Output "digest=$($manifest.manifest_digest)"

if ($script:Errors.Count -gt 0 -or $oracleExitCode -ne 0) {
  foreach ($err in $script:Errors) {
    Write-Output "error=$err"
  }
  Write-Output 'provider_harness_handoff_manifest_check=FAIL'
  exit 1
}

Write-Output 'provider_harness_handoff_manifest_check=PASS'
