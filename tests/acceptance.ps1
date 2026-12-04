param([string]$BuildDir = (Join-Path (Split-Path $PSScriptRoot -Parent) 'build'))
$ErrorActionPreference = 'Stop'
$report = Join-Path $BuildDir 'm0-report.json'
$image = Join-Path $BuildDir 'm0-blur.png'
$clip = Join-Path $PSScriptRoot 'media\test-60fps.mp4'
if (!(Test-Path $clip)) { throw 'Generate test media first.' }
if (Test-Path $report) { Remove-Item $report }
$arguments = @('--smoke-test', '--report', "`"$report`"", '--screenshot', "`"$image`"", "`"$clip`"")
$startInfo = New-Object System.Diagnostics.ProcessStartInfo
$startInfo.FileName = "$BuildDir\lumina-spike.exe"
$startInfo.Arguments = $arguments -join ' '
$startInfo.UseShellExecute = $false
$startInfo.RedirectStandardOutput = $true
$startInfo.RedirectStandardError = $true
$process = [System.Diagnostics.Process]::Start($startInfo)
$stdout = $process.StandardOutput.ReadToEndAsync()
$stderr = $process.StandardError.ReadToEndAsync()
if (!$process.WaitForExit(25000)) {
    $process.Kill()
    throw 'M0 smoke timed out; possible render-thread deadlock.'
}
$stdout.Result | Set-Content "$BuildDir\smoke-stdout.log"
$stderr.Result | Set-Content "$BuildDir\smoke-stderr.log"
if ($process.ExitCode -ne 0) {
    Get-Content "$BuildDir\smoke-stderr.log" -Tail 30
    throw "M0 smoke failed with exit code $($process.ExitCode)."
}
$result = Get-Content $report -Raw | ConvertFrom-Json
if (!$result.passed) { throw "M0 acceptance failed; inspect $report" }
$result | ConvertTo-Json -Depth 4
