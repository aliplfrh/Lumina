param(
    [Parameter(Mandatory = $true)][string]$ExePath,
    [switch]$Unregister,
    [switch]$WhatIfOnly
)
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

if (-not (Test-Path -LiteralPath $ExePath)) {
    throw "Executable not found: $ExePath"
}
$ExePath = (Resolve-Path -LiteralPath $ExePath).Path

$assocFile = Join-Path (Split-Path $PSScriptRoot -Parent) 'installer\file-associations.txt'
if (-not (Test-Path -LiteralPath $assocFile)) {
    throw "Association list missing: $assocFile"
}
$extensions = @(Get-Content -LiteralPath $assocFile |
    ForEach-Object { $_ -split '\s+' } |
    Where-Object { $_.Length -gt 0 -and -not $_.StartsWith('#') } |
    ForEach-Object { $_.ToLowerInvariant() } |
    Sort-Object -Unique)
if ($extensions.Count -eq 0) {
    throw 'No extensions parsed from file-associations.txt'
}

$appId = 'Lumina'
$progId = 'Lumina.Media'
$capPath = Join-Path (Split-Path $ExePath -Parent) 'Lumina.capabilities'
$regApp = 'HKCU:\Software\RegisteredApplications'
$regProg = 'HKCU:\Software\Classes\' + $progId
$regAppKey = 'HKCU:\Software\Classes\Applications\' + $appId
$regCap = 'HKCU:\Software\' + $appId + '\Capabilities'
$regFileCaps = $regCap + '\FileAssociations'
$regUrl = $regCap + '\URLAssociations'
$script:openWithLogged = @{}

function Set-StringValue($path, $name, $value) {
    New-Item -Path $path -Force | Out-Null
    New-ItemProperty -Path $path -Name $name -Value $value -PropertyType String -Force | Out-Null
}

if ($Unregister) {
    foreach ($ext in $extensions) {
    $key = 'HKCU:\Software\Classes\' + $ext
    $openWith = $key + '\OpenWithProgids'
    if (Test-Path $openWith) {
        Remove-ItemProperty -Path $openWith -Name $progId -ErrorAction SilentlyContinue
    }
    if (Test-Path $key) {
        $current = (Get-ItemProperty -Path $key -Name '(default)' -ErrorAction SilentlyContinue).'(default)'
        if ($current -eq $progId) {
            Remove-Item -Path $key -Recurse -Force -ErrorAction SilentlyContinue
        }
    }
    }
    Remove-Item -Path $regAppKey -Recurse -Force -ErrorAction SilentlyContinue
    Remove-Item -Path $regCap -Recurse -Force -ErrorAction SilentlyContinue
    Remove-ItemProperty -Path $regApp -Name $appId -ErrorAction SilentlyContinue
    Remove-ItemProperty -Path $regProg -Name '(default)' -ErrorAction SilentlyContinue
    Remove-Item -Path ($regProg + '\DefaultIcon') -Recurse -Force -ErrorAction SilentlyContinue
    Remove-Item -Path ($regProg + '\shell\open\command') -Recurse -Force -ErrorAction SilentlyContinue
    Remove-Item -Path $capPath -Force -ErrorAction SilentlyContinue
    Write-Output "Unregistered $appId associations."
    return
}

# Register application capabilities.
Set-StringValue $regApp $appId $progId
Set-StringValue $regCap 'ApplicationName' 'Lumina'
Set-StringValue $regCap 'ApplicationDescription' 'Lumina media player'
Set-StringValue $regProg '(default)' 'Lumina media file'
Set-StringValue $regProg 'FriendlyTypeName' 'Lumina media file'
Set-StringValue $regAppKey '(default)' $ExePath
Set-StringValue $regAppKey 'ApplicationIcon' (Join-Path (Split-Path $ExePath -Parent) 'Lumina.exe,0')
Set-StringValue ($regAppKey + '\shell\open\command') '(default)' ('"' + $ExePath + '" "%1"')
Set-StringValue ($regProg + '\DefaultIcon') '(default)' (Join-Path (Split-Path $ExePath -Parent) 'Lumina.exe,0')
Set-StringValue ($regProg + '\shell\open\command') '(default)' ('"' + $ExePath + '" "%1"')
Set-StringValue $regProg 'AppUserModelID' $appId

foreach ($ext in $extensions) {
    Set-StringValue $regFileCaps $ext $progId
    $openWith = 'HKCU:\Software\Classes\' + $ext + '\OpenWithProgids'
    New-Item -Path $openWith -Force | Out-Null
    if (-not $script:openWithLogged.ContainsKey($ext)) {
        # An empty REG_BINARY value registers the ProgId for this extension.
        New-ItemProperty -Path $openWith -Name $progId -Value ([byte[]]@()) -PropertyType Binary -Force | Out-Null
        $script:openWithLogged[$ext] = $true
    }
    Set-StringValue ('HKCU:\Software\Classes\' + $ext) '(default)' $progId
    Set-StringValue ('HKCU:\Software\Classes\' + $ext + '\OpenWithProgids') $progId ''
}

Set-StringValue $regUrl 'http' $progId
Set-StringValue $regUrl 'https' $progId

# Write capabilities manifest consumed by SetDefaultBrowser / SetUserFTA.
@(
    '<?xml version="1.0" encoding="UTF-8"?>',
    '<Associations>',
    '  <Association Identifier="http" ProgId="Lumina.Media" ApplicationName="Lumina" />',
    '  <Association Identifier="https" ProgId="Lumina.Media" ApplicationName="Lumina" />'
) + ($extensions | ForEach-Object { '  <Association Identifier="' + $_ + '" ProgId="Lumina.Media" ApplicationName="Lumina" />' }) + @(
    '</Associations>'
) | Set-Content -LiteralPath $capPath -Encoding utf8

Write-Output "Registered $appId for $($extensions.Count) extensions."
Write-Output "Default-app UI still requires the user to confirm in Windows Settings:"
Write-Output "  Settings > Apps > Default apps > Lumina > Set defaults"
Write-Output "On Windows 10 you may also run:"
Write-Output '  Dism /Online /Export-DefaultAppAssociations' -ErrorAction SilentlyContinue
if ($WhatIfOnly) {
    Write-Output 'WhatIfOnly: registry changes were still written.'
}