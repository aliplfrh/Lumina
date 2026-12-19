param(
    [string]$BuildDir = (Join-Path (Split-Path $PSScriptRoot -Parent) 'build')
)
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

# Verifies the window-sizing rules from UI-PRD S1 (AC-S1-1, AC-S1-3):
#   - the window opens at the video's own aspect
#   - it is never larger than 80% of the screen work area
#   - it is centred on that screen
#   - a portrait clip stays portrait, a scope clip stays scope
#
# Needs ffmpeg on PATH to synthesise clips; skips with exit 0 when it is absent.

$exe = Join-Path $BuildDir 'Lumina.exe'
if (-not (Test-Path -LiteralPath $exe)) { throw "Missing $exe" }
$ffmpeg = Get-Command ffmpeg.exe -ErrorAction SilentlyContinue
if (-not $ffmpeg) {
    Write-Host 'SKIP: ffmpeg not found on PATH.'
    exit 0
}

$work = Join-Path $env:TEMP 'opencode\lumina-geometry'
New-Item -ItemType Directory -Path $work -Force | Out-Null

function New-Clip([string]$Name, [string]$Size) {
    $path = Join-Path $work $Name
    if (Test-Path -LiteralPath $path) { return $path }
    & $ffmpeg.Source -hide_banner -loglevel error -f lavfi `
        -i "testsrc2=size=$Size`:rate=30:duration=1" -an `
        -c:v libx264 -preset ultrafast -pix_fmt yuv420p -y $path
    if ($LASTEXITCODE) { throw "Could not create $Name" }
    return $path
}

# Runs the app in geometry-report mode and returns the parsed JSON.
function Get-Geometry([string]$Clip, [bool]$Docked) {
    $report = Join-Path $work ((Split-Path $Clip -Leaf) + '.json')
    Remove-Item $report -Force -ErrorAction SilentlyContinue
    $info = New-Object System.Diagnostics.ProcessStartInfo
    $info.FileName = $exe
    $info.Arguments = '--geometry-report "' + $report + '" "' + $clip + '"'
    if ($Docked) { $info.Arguments += ' --docked' }
    $info.UseShellExecute = $false
    $info.CreateNoWindow = $true
    $process = [System.Diagnostics.Process]::Start($info)
    if (-not $process.WaitForExit(30000)) {
        $process.Kill()
        throw "Timed out opening $clip"
    }
    if (-not (Test-Path $report)) { throw "No geometry report for $clip" }
    return Get-Content $report -Raw | ConvertFrom-Json
}

$cases = @(
    @{ Name = 'landscape-16x9.mp4'; Size = '1280x720'; Aspect = 16 / 9 },
    @{ Name = 'portrait-9x16.mp4';  Size = '720x1280'; Aspect = 720 / 1280 },
    @{ Name = 'scope-24x10.mp4';    Size = '1920x800'; Aspect = 1920 / 800 },
    @{ Name = 'square.mp4';         Size = '720x720';  Aspect = 1.0 },
    @{ Name = 'portrait-docked.mp4'; Size = '720x1280'; Aspect = 720 / 1280; Docked = $true }
)

$failures = @()
foreach ($case in $cases) {
    $clip = New-Clip $case.Name $case.Size
    $docked = $case.ContainsKey('Docked') -and $case.Docked
    $g = Get-Geometry $clip $docked
    $inset = if ($docked) { 56 } else { 0 }
    if ($g.loadedFiles -ne 1 -or $g.chromeHeight -ne $inset -or
        $g.surfaceHeight -ne $g.windowHeight - $inset -or $g.surfaceHeight -le 0) {
        throw "Incorrect playback surface: $($g | ConvertTo-Json)"
    }
    $windowRatio = [double]$g.windowWidth / [double]$g.surfaceHeight
    $drift = [math]::Abs($windowRatio - $case.Aspect) / $case.Aspect
    $budgetW = [math]::Floor($g.screenWidth * 0.8)
    $budgetH = [math]::Floor($g.screenHeight * 0.8)
    $fits = $g.windowWidth -le $budgetW -and $g.windowHeight -le $budgetH
    $centredX = [math]::Abs(($g.windowX + $g.windowWidth / 2) - ($g.screenX + $g.screenWidth / 2)) -le 2
    $centredY = [math]::Abs(($g.windowY + $g.windowHeight / 2) - ($g.screenY + $g.screenHeight / 2)) -le 2
    $ratioOk = $drift -lt 0.01

    $line = '{0,-20} video {1,5}x{2,-5} window {3,5}x{4,-5} ratio {5:0.000} (want {6:0.000}, drift {7:P2}) fits={8} centred={9}' -f `
        $case.Name, $g.videoWidth, $g.videoHeight, $g.windowWidth, $g.windowHeight,
        $windowRatio, $case.Aspect, $drift, $fits, ($centredX -and $centredY)
    Write-Host $line

    if (-not ($ratioOk -and $fits -and $centredX -and $centredY)) { $failures += $case.Name }
}

if ($failures.Count) {
    throw "Geometry checks failed: $($failures -join ', ')"
}
Write-Host 'PASS: all clips opened at the video aspect, inside 80% of the work area, centred.'
