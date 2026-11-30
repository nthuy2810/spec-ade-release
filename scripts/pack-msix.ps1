# Pack the Windows desktop app as a signed MSIX: an installed app with a
# Start menu entry, uninstall from Settings, and in-place updates (same
# publisher, higher version).
#
#   pwsh scripts/pack-msix.ps1 -App spec-ade-gpui.exe -Server spec-ade.exe `
#     -Icons src-tauri/icons -Version 0.0.45 -Out spec-ade-windows-x64.msix `
#     -Pfx spec-ade.pfx -Password <pfx password>
#
# The server goes in the package beside the app, so the app starts it from
# there instead of writing its embedded copy out. The publisher must match the
# signing certificate's subject (CN=Spec ADE).
param(
  [Parameter(Mandatory)] [string] $App,
  [Parameter(Mandatory)] [string] $Server,
  [Parameter(Mandatory)] [string] $Icons,
  [Parameter(Mandatory)] [string] $Version,
  [Parameter(Mandatory)] [string] $Out,
  [Parameter(Mandatory)] [string] $Pfx,
  [Parameter(Mandatory)] [string] $Password
)
$ErrorActionPreference = 'Stop'

# MSIX versions are four numbers: v0.0.45-prerelease -> 0.0.45.0.
$numbers = @(($Version -replace '^v', '' -replace '-.*$', '').Split('.') | Where-Object { $_ -match '^\d+$' })
while ($numbers.Count -lt 3) { $numbers += '0' }
$msixVersion = ($numbers[0..2] + '0') -join '.'

$kit = Get-ChildItem 'C:\Program Files (x86)\Windows Kits\10\bin\*\x64\makeappx.exe' |
  Sort-Object FullName -Descending | Select-Object -First 1
if (-not $kit) { throw 'makeappx.exe not found (install the Windows SDK)' }
$makeappx = $kit.FullName
$signtool = Join-Path $kit.DirectoryName 'signtool.exe'

$layout = Join-Path ([IO.Path]::GetTempPath()) "spec-ade-msix-$PID"
if (Test-Path $layout) { Remove-Item -Recurse -Force $layout }
New-Item -ItemType Directory -Force "$layout\Assets" | Out-Null
Copy-Item $App "$layout\spec-ade-gpui.exe"
Copy-Item $Server "$layout\spec-ade.exe"
Copy-Item (Join-Path $Icons 'StoreLogo.png') "$layout\Assets\StoreLogo.png"
Copy-Item (Join-Path $Icons 'Square150x150Logo.png') "$layout\Assets\Square150x150Logo.png"
Copy-Item (Join-Path $Icons 'Square44x44Logo.png') "$layout\Assets\Square44x44Logo.png"

@"
<?xml version="1.0" encoding="utf-8"?>
<Package
  xmlns="http://schemas.microsoft.com/appx/manifest/foundation/windows10"
  xmlns:uap="http://schemas.microsoft.com/appx/manifest/uap/windows10"
  xmlns:rescap="http://schemas.microsoft.com/appx/manifest/foundation/windows10/restrictedcapabilities"
  IgnorableNamespaces="uap rescap">
  <Identity Name="SpecADE" Publisher="CN=Spec ADE" Version="$msixVersion" ProcessorArchitecture="x64" />
  <Properties>
    <DisplayName>Spec ADE</DisplayName>
    <PublisherDisplayName>Spec ADE</PublisherDisplayName>
    <Logo>Assets\StoreLogo.png</Logo>
  </Properties>
  <Dependencies>
    <TargetDeviceFamily Name="Windows.Desktop" MinVersion="10.0.17763.0" MaxVersionTested="10.0.26100.0" />
  </Dependencies>
  <Resources>
    <Resource Language="en-us" />
  </Resources>
  <Applications>
    <Application Id="SpecADE" Executable="spec-ade-gpui.exe" EntryPoint="Windows.FullTrustApplication">
      <uap:VisualElements
        DisplayName="Spec ADE"
        Description="Spec ADE desktop app"
        BackgroundColor="transparent"
        Square150x150Logo="Assets\Square150x150Logo.png"
        Square44x44Logo="Assets\Square44x44Logo.png" />
    </Application>
  </Applications>
  <Capabilities>
    <rescap:Capability Name="runFullTrust" />
  </Capabilities>
</Package>
"@ | Set-Content -Encoding utf8 "$layout\AppxManifest.xml"

if (Test-Path $Out) { Remove-Item -Force $Out }
& $makeappx pack /d $layout /p $Out /o
if ($LASTEXITCODE -ne 0) { throw "makeappx failed ($LASTEXITCODE)" }
& $signtool sign /fd SHA256 /f $Pfx /p $Password $Out
if ($LASTEXITCODE -ne 0) { throw "signtool failed ($LASTEXITCODE)" }
Remove-Item -Recurse -Force $layout
Write-Host "$Out ($msixVersion): $((Get-Item $Out).Length) bytes"
