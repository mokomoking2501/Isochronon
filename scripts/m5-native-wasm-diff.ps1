param(
  [int]$Seed = 42,
  [ValidateSet("wasm", "wasm-gc")]
  [string]$WasmTarget = "wasm",
  [string]$VsDevCmd = $env:VSDEVCMD
)

$ErrorActionPreference = "Stop"

$scriptRoot = Split-Path -Parent $MyInvocation.MyCommand.Path
$repoRoot = Split-Path -Parent $scriptRoot

if (-not $VsDevCmd) {
  $candidate = "C:\Program Files\Microsoft Visual Studio\18\Enterprise\Common7\Tools\VsDevCmd.bat"
  if (Test-Path -LiteralPath $candidate) {
    $VsDevCmd = $candidate
  }
}

function Select-DigestLine {
  param([string[]]$Output)
  $line = $Output | Where-Object { $_ -like "scenario=p2p|*" } | Select-Object -Last 1
  if (-not $line) {
    throw "digest line not found in command output"
  }
  $line
}

Push-Location $repoRoot
try {
  $wasmOutput = & moon run --target $WasmTarget lockwire\cmd\main -- m5-digest --seed $Seed
  if ($LASTEXITCODE -ne 0) {
    throw "wasm digest command failed with exit code $LASTEXITCODE"
  }
  $wasmLine = Select-DigestLine -Output $wasmOutput

  if (-not $VsDevCmd -or -not (Test-Path -LiteralPath $VsDevCmd)) {
    throw "VsDevCmd.bat not found; pass -VsDevCmd or set VSDEVCMD for native target execution"
  }

  $nativeCommand = "`"$VsDevCmd`" -arch=x64 -host_arch=x64 && moon run --target native lockwire\cmd\main -- m5-digest --seed $Seed"
  $nativeOutput = & cmd /d /c $nativeCommand
  if ($LASTEXITCODE -ne 0) {
    throw "native digest command failed with exit code $LASTEXITCODE"
  }
  $nativeLine = Select-DigestLine -Output $nativeOutput

  if ($nativeLine -ne $wasmLine) {
    Write-Error "native/wasm digest mismatch`nnative: $nativeLine`n$($WasmTarget): $wasmLine"
  }

  "M5 native/wasm digest match: $nativeLine"
} finally {
  Pop-Location
}
