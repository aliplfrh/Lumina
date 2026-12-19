param([string]$BuildDir = (Join-Path (Split-Path $PSScriptRoot -Parent) 'build'))
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

# Exercise the real player with ephemeral preferences. Silence avoids changing
# the listener's volume and nested directories keep cover.jpg out of other cases.
$work = Join-Path $BuildDir 'mode-checks'
New-Item -ItemType Directory -Force -Path "$work\album" | Out-Null
function New-Sample([string[]]$Options) {
    & ffmpeg.exe -hide_banner -loglevel error -y @Options
    if ($LASTEXITCODE) { throw "ffmpeg failed: $Options" }
}
New-Sample @('-f','lavfi','-i','anullsrc=r=44100:cl=stereo','-t','8','-c:a','flac',
             '-metadata','artist=Lumina Test','-metadata','album=Quiet','-metadata','title=Still',
             "$work\plain.flac")
New-Sample @('-f','lavfi','-i','color=c=teal:s=240x240','-frames:v','1',"$work\album\cover.jpg")
Copy-Item "$work\plain.flac" "$work\album\track.flac" -Force
New-Sample @('-i',"$work\plain.flac",'-i',"$work\album\cover.jpg",'-map','0:a','-map','1:v',
             '-c','copy','-disposition:v:0','attached_pic',"$work\embedded.flac")
New-Sample @('-f','lavfi','-i','color=c=navy:s=640x360:r=24','-i',"$work\plain.flac",'-t','6',
             '-c:v','libx264','-preset','ultrafast','-c:a','aac',"$work\video.mp4")

New-Sample @('-i',"$work\embedded.flac",'-t','1','-map','0','-c','copy',"$work\intro.flac")

function Test-Mode([string]$Name, [bool]$Music, [bool]$Artwork, [string]$Next = '') {
    $report = "$work\$Name.json"
    $image = "$work\$Name.png"
    Remove-Item $report,$image -ErrorAction SilentlyContinue
    $info = New-Object System.Diagnostics.ProcessStartInfo
    $info.FileName = "$BuildDir\Lumina.exe"
    $info.UseShellExecute = $false
    $info.RedirectStandardError = $true
    $info.Arguments = "--geometry-report `"$report`" --screenshot `"$image`" `"$work\$Name`""
    if ($Next) { $info.Arguments += " `"$work\$Next`"" }
    $proc = [System.Diagnostics.Process]::Start($info)
    $stderr = $proc.StandardError.ReadToEndAsync()
    if (!$proc.WaitForExit(20000)) {
        $proc.Kill()
        throw "Player timed out: $Name"
    }
    $stderr.Result | Set-Content "$work\$Name.log"
    if ($proc.ExitCode -ne 0 -or !(Test-Path $image)) { throw "Player failed: $Name. See $Name.log" }
    $g = Get-Content $report -Raw | ConvertFrom-Json
    if (($Next -and $g.loadedFiles -ne 2) -or !$g.hasMedia -or $g.position -le 0 -or $g.audioOnly -ne $Music -or
        $g.musicMode -ne $Music -or $g.mainVisible -eq $Music -or $g.hasArtwork -ne $Artwork -or
        ($Music -and ($g.artist -ne 'Lumina Test' -or $g.album -ne 'Quiet'))) {
        throw "Unexpected player state: $(Get-Content $report -Raw)"
    }
    Write-Host "PASS $Name (music=$Music, artwork=$Artwork)"
}
Test-Mode 'plain.flac' $true $false
Test-Mode 'embedded.flac' $true $true
Test-Mode 'album\track.flac' $true $true
Test-Mode 'video.mp4' $false $false
Test-Mode 'intro.flac' $false $false 'video.mp4'
