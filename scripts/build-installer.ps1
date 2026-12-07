param(
    [switch]$SkipBuild,
    [switch]$SkipTests,
    [string]$Version = '0.1.1'
)
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
$root = Split-Path $PSScriptRoot -Parent
$build = Join-Path $root 'build'
$dist = Join-Path $root 'dist'
$exe = Join-Path $build 'Lumina.exe'

function Write-Step($text) { Write-Host "==> $text" -ForegroundColor Cyan }

# Lumina.exe is a GUI-subsystem binary: calling it directly returns at once and
# never sets $LASTEXITCODE. Start it with redirection so the helpers can read
# the result and wait for exit.
function Invoke-Lumina {
    param(
        [Parameter(Mandatory = $true)][string]$Program,
        [string[]]$Arguments = @()
    )
    $info = New-Object System.Diagnostics.ProcessStartInfo
    $info.FileName = $Program
    $info.Arguments = ($Arguments | ForEach-Object { if ($_ -match '\s') { '"' + $_ + '"' } else { $_ } }) -join ' '
    $info.UseShellExecute = $false
    $info.RedirectStandardOutput = $true
    $info.RedirectStandardError = $true
    $info.CreateNoWindow = $true
    $process = [System.Diagnostics.Process]::Start($info)
    $stdout = $process.StandardOutput.ReadToEnd()
    $stderr = $process.StandardError.ReadToEnd()
    $process.WaitForExit()
    [pscustomobject]@{
        ExitCode = $process.ExitCode
        StdOut   = $stdout
        StdErr   = $stderr
    }
}

if (-not $SkipBuild) {
    Write-Step 'Building release binaries'
    $buildArgs = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', (Join-Path $PSScriptRoot 'build.ps1'))
    if ($SkipTests) { $buildArgs += '-Test' }  # build.ps1 -Test runs the suite
    & powershell.exe @buildArgs
    if ($LASTEXITCODE) { throw 'Build failed.' }
}

if (-not (Test-Path -LiteralPath $exe)) { throw "Missing $exe" }

# Only the build-directory copy can lock files being packaged. A running
# installed copy has its own DLLs and should not prevent creating a release.
$runningBuild = Get-CimInstance Win32_Process -Filter "name = 'Lumina.exe'" |
    Where-Object { $_.ExecutablePath -and
        [string]::Equals($_.ExecutablePath, $exe, [System.StringComparison]::OrdinalIgnoreCase) }
if ($runningBuild) {
    throw 'The build-directory Lumina.exe is running. Close it before packaging.'
}

Write-Step 'Cleaning dist'
if (Test-Path -LiteralPath $dist) {
    Get-ChildItem -LiteralPath $dist -Force | Remove-Item -Recurse -Force
} else {
    New-Item -ItemType Directory -Path $dist | Out-Null
}

Write-Step 'Verifying the file-type list in the binary'
$probe = Invoke-Lumina -Program $exe -Arguments @('--list-types')
if ($probe.ExitCode -ne 0 -or -not $probe.StdOut.Trim()) {
    throw "Lumina.exe --list-types failed (exit $($probe.ExitCode)): $($probe.StdErr)"
}
$types = @($probe.StdOut -split "`r?`n" | Where-Object { $_.Trim() })
Write-Host ("    {0} extensions compiled in" -f $types.Count)

Write-Step 'Collecting installer inputs'
$runtimeDirs = @('platforms', 'imageformats', 'iconengines', 'networkinformation', 'tls', 'generic', 'qml')
foreach ($dir in $runtimeDirs) {
    $source = Join-Path $build $dir
    if (-not (Test-Path -LiteralPath $source)) {
        throw "Qt deployment incomplete: $source missing. Re-run scripts\build.ps1."
    }
}
foreach ($name in @('LICENSE', 'LICENSES', 'docs')) {
    $path = Join-Path $root $name
    if (-not (Test-Path -LiteralPath $path)) { throw "Missing $path" }
}

$iscc = @(
    "${env:ProgramFiles(x86)}\Inno Setup 6\ISCC.exe",
    "$env:ProgramFiles\Inno Setup 6\ISCC.exe",
    "$env:LOCALAPPDATA\Programs\Inno Setup 6\ISCC.exe"
) | Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1

$iss = Join-Path $root 'installer\lumina.iss'
if ($iscc) {
    Write-Step "Compiling installer with $iscc"
    $outDir = $dist
    & $iscc "/DSourceDir=$root" "/DMyAppVersion=$Version" "/O$outDir" $iss | ForEach-Object { "    $_" }
    if ($LASTEXITCODE) { throw "ISCC failed with exit code $LASTEXITCODE." }
} else {
    Write-Warning 'Inno Setup 6 not found, so no setup .exe was built.'
    Write-Host '    Install it with:  winget install -e --id JRSoftware.InnoSetup'
    Write-Host '    Then re-run:      powershell -File scripts\build-installer.ps1 -SkipBuild'
}

Write-Step 'Staging a portable copy'
$portable = Join-Path $dist 'Lumina-portable'
New-Item -ItemType Directory -Path $portable | Out-Null
Copy-Item -LiteralPath $exe -Destination $portable
Get-ChildItem -LiteralPath $build -Filter *.dll -File | Copy-Item -Destination $portable
foreach ($dir in $runtimeDirs) {
    Copy-Item -LiteralPath (Join-Path $build $dir) -Destination $portable -Recurse
}
Copy-Item -LiteralPath (Join-Path $root 'LICENSE') -Destination $portable
Copy-Item -LiteralPath (Join-Path $root 'LICENSES') -Destination $portable -Recurse
Copy-Item -LiteralPath (Join-Path $root 'docs') -Destination $portable -Recurse
Compress-Archive -Path (Join-Path $portable '*') -DestinationPath (Join-Path $dist 'Lumina-portable.zip') -Force

Write-Step 'Done'
Get-ChildItem -LiteralPath $dist -File | Select-Object Name, @{n = 'MB'; e = { [math]::Round($_.Length / 1MB, 1) } } | Format-Table -AutoSize
