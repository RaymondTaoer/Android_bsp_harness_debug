<#
.SYNOPSIS
  Thin ASCII-only wrapper for install-windows-mcp.js.

.DESCRIPTION
  PowerShell 5.1 cannot parse ~/.claude.json safely:
    - ConvertFrom-Json rejects keys that differ only by case
      (e.g. "deepseek-v4.1-flash[1M]" vs "[1m]");
    - a BOM-less UTF-8 .ps1 is read as the ANSI code page, breaking non-ASCII.
  The real work is done by Node (already required by codegraph), whose JSON.parse
  keeps case-distinct keys intact.

  Dry-run by default. Add -Apply to write; it backs up ~/.claude.json first.

.PARAMETER TreeRoot
  Shared tree root. Default: Y:\RK3562Android

.PARAMETER Apply
  Write changes.

.EXAMPLE
  powershell -ExecutionPolicy Bypass -File Y:\RK3562Android\features\.harness\bin\install-windows-mcp.ps1
  powershell -ExecutionPolicy Bypass -File Y:\RK3562Android\features\.harness\bin\install-windows-mcp.ps1 -Apply
#>
param(
  [string]$TreeRoot = "Y:\RK3562Android",
  [switch]$Apply
)

$ErrorActionPreference = "Stop"

$js = Join-Path $TreeRoot "features\.harness\bin\install-windows-mcp.js"
if (-not (Test-Path $js)) {
  throw "not found: $js (is Y: mounted and harness installed?)"
}

$nodeCmd = Get-Command node -ErrorAction SilentlyContinue
if ($nodeCmd) {
  $nodeExe = $nodeCmd.Source
} else {
  $candidates = @(
    (Join-Path $env:ProgramFiles "nodejs\node.exe"),
    (Join-Path $env:LOCALAPPDATA "Programs\nodejs\node.exe")
  )
  $nodeExe = $candidates | Where-Object { Test-Path $_ } | Select-Object -First 1
  if (-not $nodeExe) {
    throw "node not found. Install Node.js or add it to PATH (codegraph also needs it)."
  }
}

$nodeArgs = @($js, "--tree", $TreeRoot)
if ($Apply) { $nodeArgs += "--apply" }

& $nodeExe @nodeArgs
exit $LASTEXITCODE
