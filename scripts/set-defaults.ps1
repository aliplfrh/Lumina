param(
    [string]$ExePath
)
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

# Registers Lumina for every format it plays, then opens the Windows page where
# the remaining types can be confirmed. See docs/default-app.md for why that
# second step is not scriptable (per-user UserChoice hash).

$candidates = @(
    $ExePath,
    (Join-Path (Split-Path $PSScriptRoot -Parent) 'build\Lumina.exe'),
    (Join-Path $env:LOCALAPPDATA 'Programs\Lumina\Lumina.exe'),
    (Join-Path $env:ProgramFiles 'Lumina\Lumina.exe')
) | Where-Object { $_ }

$exe = $candidates | Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1
if (-not $exe) {
    throw 'Lumina.exe not found. Build it first (scripts\build.ps1) or pass -ExePath <path>.'
}
$exe = (Resolve-Path -LiteralPath $exe).Path

& $exe --set-defaults
exit $LASTEXITCODE