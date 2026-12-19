param(
    [string]$QtRoot = "$env:LOCALAPPDATA\LuminaDev\Qt\6.8.3\msvc2022_64",
    [switch]$Test
)
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
$vswhere = "${env:ProgramFiles(x86)}\Microsoft Visual Studio\Installer\vswhere.exe"
$vs = & $vswhere -latest -products '*' -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath
if (!$vs) { throw 'MSVC 2022 C++ tools are required.' }
if (!(Test-Path "$QtRoot\lib\cmake\Qt6\Qt6Config.cmake")) { throw "Qt 6.7+ SDK missing: $QtRoot" }

# Import only this process's developer environment; do not modify global PATH.
$devEnvironment = & $env:ComSpec /d /s /c "`"$vs\Common7\Tools\VsDevCmd.bat`" -no_logo -arch=x64 -host_arch=x64 >nul && set"
if ($LASTEXITCODE) { throw 'Could not initialize MSVC environment.' }
foreach ($line in $devEnvironment) {
    if ($line -match '^([^=]+)=(.*)$') {
        [Environment]::SetEnvironmentVariable($matches[1], $matches[2], 'Process')
    }
}
$env:PATH = "$QtRoot\bin;$env:PATH"
$cmake = "$vs\Common7\IDE\CommonExtensions\Microsoft\CMake\CMake\bin\cmake.exe"
$ninja = "$vs\Common7\IDE\CommonExtensions\Microsoft\CMake\Ninja\ninja.exe"
$mpv = Join-Path $root 'third_party\mpv'
if (!(Test-Path "$mpv\mpv.lib")) {
    $exports = & dumpbin.exe /nologo /exports "$mpv\libmpv-2.dll"
    if ($LASTEXITCODE) { throw 'Could not inspect libmpv exports.' }
    $names = @($exports | ForEach-Object {
        if ($_ -match '^\s+\d+\s+[0-9A-F]+\s+[0-9A-F]+\s+(mpv_\w+)\s*$') { $matches[1] }
    })
    if ($names.Count -lt 30) { throw 'Unexpected libmpv export table.' }
    @('LIBRARY libmpv-2.dll', 'EXPORTS') + $names | Set-Content "$mpv\mpv.def" -Encoding ascii
    & lib.exe /nologo "/def:$mpv\mpv.def" /machine:x64 "/out:$mpv\mpv.lib"
    if ($LASTEXITCODE) { throw 'Could not generate MSVC import library.' }
}
& $cmake -S $root -B "$root\build" -G Ninja "-DCMAKE_MAKE_PROGRAM=$ninja" "-DCMAKE_PREFIX_PATH=$QtRoot" -DCMAKE_BUILD_TYPE=Release
if ($LASTEXITCODE) { throw 'CMake configuration failed.' }
& $cmake --build "$root\build" --parallel
if ($LASTEXITCODE) { throw 'Build failed.' }
& "$QtRoot\bin\windeployqt.exe" --release --verbose 0 --no-translations --no-compiler-runtime --qmldir "$root\src\ui\qml" "$root\build\Lumina.exe"
if ($LASTEXITCODE) { throw 'Qt deployment failed.' }
if ($Test) {
    & "$PSScriptRoot\..\tests\generate-media.ps1"
    & "$vs\Common7\IDE\CommonExtensions\Microsoft\CMake\CMake\bin\ctest.exe" --test-dir "$root\build" --output-on-failure
    if ($LASTEXITCODE) { throw 'Controller tests failed.' }
    & "$PSScriptRoot\..\tests\acceptance.ps1"
    & "$PSScriptRoot\..\tests\geometry.ps1"
    & "$PSScriptRoot\..\tests\player-modes.ps1"
}
