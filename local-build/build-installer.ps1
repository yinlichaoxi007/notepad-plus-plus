param(
    [string]$RepoRoot = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path,
    [string]$Makensis = ''
)

$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $true

$RepoRoot = (Resolve-Path $RepoRoot).Path
$distRoot = Join-Path $RepoRoot 'dist'
$dist = Join-Path $distRoot 'Notepad++-local-x64'
$exe = Join-Path $dist 'notepad++.exe'
$setup = Join-Path $distRoot 'Notepad++-local-x64-setup.exe'
$stage = Join-Path $distRoot 'installer-stage'

function Find-Makensis([string]$ExplicitPath) {
    if ($ExplicitPath -and (Test-Path -LiteralPath $ExplicitPath)) {
        return (Resolve-Path -LiteralPath $ExplicitPath).Path
    }

    $cmd = Get-Command makensis -ErrorAction SilentlyContinue
    if ($cmd) {
        return $cmd.Source
    }

    $candidates = @(
        (Join-Path ${env:ProgramFiles(x86)} 'NSIS\makensis.exe'),
        (Join-Path $env:ProgramFiles 'NSIS\makensis.exe'),
        'E:\Program Files (x86)\NSIS\makensis.exe'
    ) | Where-Object { $_ -and (Test-Path -LiteralPath $_) }

    $first = $candidates | Select-Object -First 1
    if ($first) {
        return (Resolve-Path -LiteralPath $first).Path
    }

    throw 'makensis not found. Install NSIS or pass -Makensis <path>.'
}

if (-not (Test-Path -LiteralPath $exe)) {
    & (Join-Path $PSScriptRoot 'build-clean.ps1') -RepoRoot $RepoRoot
}

$version = (Get-Item -LiteralPath $exe).VersionInfo.FileVersion
if (-not $version) {
    throw 'Could not read FileVersion from notepad++.exe.'
}
$version = $version.Trim()
if ($version -notmatch '^\d+\.\d+\.\d+\.\d+$') {
    throw "Unexpected FileVersion format: $version"
}

$makensis = Find-Makensis $Makensis

if (Test-Path -LiteralPath $stage) {
    Remove-Item -LiteralPath $stage -Recurse -Force
}
$coreDir = Join-Path $stage 'core'
$componentsDir = Join-Path $stage 'components'
New-Item -ItemType Directory -Path $coreDir -Force | Out-Null
New-Item -ItemType Directory -Path $componentsDir -Force | Out-Null

# Main files are always installed. Optional components are kept separate so
# the installer can expose them as checkboxes.
$coreFiles = @(
    'notepad++.exe',
    'langs.model.xml',
    'stylers.model.xml',
    'LICENSE',
    'disableNppAutoUpdate.xml',
    'change.log',
    'readme.txt',
    'BUILD-INFO.txt'
)
foreach ($name in $coreFiles) {
    $source = Join-Path $dist $name
    if (-not (Test-Path -LiteralPath $source)) {
        throw "Required installer file is missing: $source"
    }
    Copy-Item -LiteralPath $source -Destination $coreDir -Force
}

$componentDirs = @('autoCompletion', 'functionList', 'localization', 'themes', 'userDefineLangs')
foreach ($name in $componentDirs) {
    $source = Join-Path $dist $name
    if (-not (Test-Path -LiteralPath $source)) {
        throw "Optional installer component is missing: $source"
    }
    $dest = Join-Path $componentsDir $name
    New-Item -ItemType Directory -Path $dest -Force | Out-Null
    Copy-Item -Path (Join-Path $source '*') -Destination $dest -Recurse -Force
}

Write-Host 'Building Explorer context menu DLL ...'
$contextMenuDir = Join-Path $componentsDir 'contextMenu'
& (Join-Path $PSScriptRoot 'build-context-menu.ps1') -RepoRoot $RepoRoot -OutputDir $contextMenuDir
if (-not (Test-Path -LiteralPath (Join-Path $contextMenuDir 'NppShell.dll'))) {
    throw 'NppShell.dll was not produced for the installer.'
}

$nsi = Join-Path $PSScriptRoot 'installer.nsi'
Write-Host "Building installer for $version ..."
& $makensis /V2 "/DAPPVERSION=$version" $nsi
if ($LASTEXITCODE -ne 0) {
    throw "makensis failed with exit code $LASTEXITCODE"
}
if (-not (Test-Path -LiteralPath $setup)) {
    throw "Installer output not found: $setup"
}

$zip = Join-Path $distRoot 'Notepad++-local-x64.zip'
$hashLines = @()
foreach ($file in @($zip, $setup)) {
    if (Test-Path -LiteralPath $file) {
        $hash = (Get-FileHash -Algorithm SHA256 -LiteralPath $file).Hash
        $hashLines += ("{0}  {1}" -f $hash, (Split-Path -Leaf $file))
    }
}
Set-Content -LiteralPath (Join-Path $distRoot 'SHA256.txt') -Value $hashLines -Encoding ascii

Remove-Item -LiteralPath $stage -Recurse -Force -ErrorAction SilentlyContinue

Write-Host "Installer: $setup"
Write-Host "SHA256: $(Join-Path $distRoot 'SHA256.txt')"
