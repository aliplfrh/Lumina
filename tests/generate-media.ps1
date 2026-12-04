$ErrorActionPreference = 'Stop'
$media = Join-Path $PSScriptRoot 'media'
$clip = Join-Path $media 'test-60fps.mp4'
if (Test-Path $clip) { return }
New-Item -ItemType Directory -Path $media -Force | Out-Null
& ffmpeg.exe -hide_banner -loglevel error -f lavfi -i 'testsrc2=size=1280x720:rate=60:duration=5' -an -c:v libx264 -preset ultrafast -crf 25 -pix_fmt yuv420p -y $clip
if ($LASTEXITCODE) { throw 'Test clip generation failed (FFmpeg with libx264 required).' }
