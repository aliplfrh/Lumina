param(
    [string]$ExePath,
    [switch]$Unregister
)
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

# Registration belongs to the executable: it owns the compiled extension list
# (src/resources/file-associations.txt), the ProgID and the capabilities
# manifest. This wrapper only locates the binary and forwards the flag, so the
# app, the installer and this script can never disagree.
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

if ($Unregister) {
    & $exe --unregister-defaults | Write-Output
    exit $LASTEXITCODE
}

& $exe --register-defaults | Write-Output
exit $LASTEXITCODE