$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
Set-Location $root

$resourcesDir = (Resolve-Path 'src\resources').Path

function Lines($paths) {
    foreach ($path in $paths) {
        Push-Location $resourcesDir
        $relative = (Resolve-Path -Relative $path.FullName) -replace '\\', '/'
        Pop-Location
        '    <file alias="{0}">{1}</file>' -f $path.Name, $relative
    }
}

$lines = @('<RCC>', '  <qresource prefix="/qml">')
$lines += @(
    '    <file alias="Theme.qml">../ui/qml/Theme.qml</file>',
    '    <file alias="Metrics.qml">../ui/qml/Metrics.qml</file>',
    '    <file alias="UiSettings.qml">../ui/qml/UiSettings.qml</file>',
    '    <file alias="ScreenHints.qml">../ui/qml/ScreenHints.qml</file>',
    '    <file alias="qmldir">../ui/qml/qmldir</file>',
    '    <file alias="Main.qml">../ui/qml/Main.qml</file>',
    '    <file alias="VideoSurface.qml">../ui/qml/VideoSurface.qml</file>',
    '    <file alias="DarkMenu.qml">../ui/qml/DarkMenu.qml</file>',
    '    <file alias="osc/IconButton.qml">../ui/qml/osc/IconButton.qml</file>',
    '    <file alias="osc/VolumeSlider.qml">../ui/qml/osc/VolumeSlider.qml</file>',
    '    <file alias="osc/SeekBar.qml">../ui/qml/osc/SeekBar.qml</file>',
    '    <file alias="osc/FloatingOSC.qml">../ui/qml/osc/FloatingOSC.qml</file>'
)
$lines += '  </qresource>'

$lines += '  <qresource prefix="/qml/components">'
$lines += Lines (Get-ChildItem 'src\ui\qml\components' -Filter *.qml | Sort-Object Name)
$lines += '  </qresource>'

$lines += '  <qresource prefix="/qml/panels">'
$lines += Lines (Get-ChildItem 'src\ui\qml\panels' -Filter *.qml -ErrorAction SilentlyContinue | Sort-Object Name)
$lines += '  </qresource>'

$lines += '  <qresource prefix="/qml/windows">'
$lines += Lines (Get-ChildItem 'src\ui\qml\windows' -Filter *.qml -ErrorAction SilentlyContinue | Sort-Object Name)
$lines += '  </qresource>'

$lines += '  <qresource prefix="/qml/settings">'
$lines += Lines (Get-ChildItem 'src\ui\qml\settings' -Filter *.qml -ErrorAction SilentlyContinue | Sort-Object Name)
$lines += '  </qresource>'

$lines += '  <qresource prefix="/qml/dialogs">'
$lines += Lines (Get-ChildItem 'src\ui\qml\dialogs' -Filter *.qml -ErrorAction SilentlyContinue | Sort-Object Name)
$lines += '  </qresource>'

$lines += '  <qresource prefix="/icons">'
$lines += Lines (Get-ChildItem 'src\resources\icons' -File -Filter *.svg | Sort-Object Name)
$lines += '  </qresource>'

# The app mark is referenced by the "about" surfaces; the executable icon is
# compiled in from src/resources/lumina.rc.
$lines += '  <qresource prefix="/branding">'
$lines += '    <file alias="lumina.png">icons/lumina.png</file>'
$lines += '  </qresource>'

# One association list for the app, the installer and register-defaults.ps1.
$lines += '  <qresource prefix="/associations">'
$lines += '    <file alias="file-associations.txt">file-associations.txt</file>'
$lines += '  </qresource>'

$lines += '  <qresource prefix="/icons/doc">'
$lines += Lines (Get-ChildItem 'src\resources\icons\doc' -File -Filter *.png | Sort-Object Name)
$lines += '  </qresource>'

if (Test-Path 'src\resources\fonts') {
    $lines += '  <qresource prefix="/fonts">'
    $lines += Lines (Get-ChildItem 'src\resources\fonts' -File -Filter *.ttf | Sort-Object Name)
    $lines += '  </qresource>'
}

if (Test-Path 'tools\preview') {
    $lines += '  <qresource prefix="/preview">'
    $lines += Lines (Get-ChildItem 'tools\preview' -Filter *.qml | Sort-Object Name)
    $lines += '  </qresource>'
}
$lines += '</RCC>'

$lines | Set-Content 'src\resources\qml.qrc' -Encoding ascii
"Generated src/resources/qml.qrc with $($lines.Count) lines."
