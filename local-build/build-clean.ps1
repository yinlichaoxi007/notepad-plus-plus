param(
    [string]$RepoRoot = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path,
    [ValidateSet('x64', 'Win32', 'ARM64')]
    [string]$Platform = 'x64',
    [ValidateSet('Release', 'Debug')]
    [string]$Configuration = 'Release',
    [string]$MsBuild = ''
)

$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $true

$RepoRoot = (Resolve-Path $RepoRoot).Path
$sln = Join-Path $RepoRoot 'PowerEditor\visual.net\notepadPlus.sln'
$outDir = Join-Path $RepoRoot ('PowerEditor\bin' + $(if ($Platform -eq 'x64') { '64' } elseif ($Platform -eq 'Win32') { '' } else { 'arm64' }))
$distRoot = Join-Path $RepoRoot 'dist'
$dist = Join-Path $distRoot ('Notepad++-local-' + $Platform.ToLower())

function Find-MSBuild([string]$ExplicitPath) {
    if ($ExplicitPath -and (Test-Path -LiteralPath $ExplicitPath)) {
        return (Resolve-Path -LiteralPath $ExplicitPath).Path
    }

    $vswhereCandidates = @(
        (Join-Path ${env:ProgramFiles(x86)} 'Microsoft Visual Studio\Installer\vswhere.exe'),
        (Join-Path $env:ProgramFiles 'Microsoft Visual Studio\Installer\vswhere.exe')
    ) | Where-Object { $_ -and (Test-Path -LiteralPath $_) }

    foreach ($vswhere in $vswhereCandidates) {
        $found = & $vswhere -latest -products '*' -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -find 'MSBuild\**\Bin\MSBuild.exe' 2>$null | Select-Object -First 1
        if ($found -and (Test-Path -LiteralPath $found)) {
            return (Resolve-Path -LiteralPath $found).Path
        }
    }

    $cmd = Get-Command msbuild -ErrorAction SilentlyContinue
    if ($cmd) {
        return $cmd.Source
    }

    throw 'MSBuild not found. Install Visual Studio with the C++ workload, or pass -MsBuild <path>.'
}

$MsBuild = Find-MSBuild $MsBuild

& (Join-Path $PSScriptRoot 'clean-ui.ps1') -RepoRoot $RepoRoot

Write-Host "Building $Configuration|$Platform ..."
& $MsBuild $sln /m /p:Configuration=$Configuration /p:Platform=$Platform /verbosity:minimal
if ($LASTEXITCODE -ne 0) {
    throw "MSBuild failed with exit code $LASTEXITCODE"
}

$exe = Join-Path $outDir 'notepad++.exe'
if (-not (Test-Path -LiteralPath $exe)) {
    throw "Build output not found: $exe"
}

if (Test-Path -LiteralPath $dist) {
    Remove-Item -LiteralPath $dist -Recurse -Force
}
New-Item -ItemType Directory -Path $dist -Force | Out-Null

Copy-Item -LiteralPath $exe -Destination $dist
Copy-Item -LiteralPath (Join-Path $RepoRoot 'PowerEditor\src\langs.model.xml') -Destination $dist
Copy-Item -LiteralPath (Join-Path $RepoRoot 'PowerEditor\src\stylers.model.xml') -Destination $dist
foreach ($pair in @(
    @('PowerEditor\installer\APIs', 'autoCompletion'),
    @('PowerEditor\installer\functionList', 'functionList'),
    @('PowerEditor\installer\nativeLang', 'localization'),
    @('PowerEditor\installer\themes', 'themes'),
    @('PowerEditor\bin\userDefineLangs', 'userDefineLangs')
)) {
    $dest = Join-Path $dist $pair[1]
    New-Item -ItemType Directory -Path $dest -Force | Out-Null
    Copy-Item -Path (Join-Path $RepoRoot ($pair[0] + '\*')) -Destination $dest -Recurse -Force
}
Copy-Item -LiteralPath (Join-Path $RepoRoot 'PowerEditor\installer\xml4Config\disableNppAutoUpdate.xml') -Destination $dist
Copy-Item -LiteralPath (Join-Path $RepoRoot 'PowerEditor\installer\xml4Config\doLocalConf.xml') -Destination $dist
Copy-Item -LiteralPath (Join-Path $RepoRoot 'LICENSE') -Destination $dist

# Keep the shipped notes neutral; never ship the upstream change log.
Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'assets\change.log') -Destination $dist
Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'assets\readme.txt') -Destination $dist

# No updater payload: this is a local build and must not overwrite itself
# with an upstream binary.
$updater = Join-Path $dist 'updater'
if (Test-Path -LiteralPath $updater) {
    Remove-Item -LiteralPath $updater -Recurse -Force
}

$commit = (& git -C $RepoRoot rev-parse --short HEAD 2>$null)
$branch = (& git -C $RepoRoot rev-parse --abbrev-ref HEAD 2>$null)
$buildInfo = @"
Notepad++ local clean build
Commit: $commit
Branch: $branch
Configuration: $Configuration
Platform: $Platform
Built: $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')
Notes: auto-update disabled; release-notes/update-announcement UI removed.
"@
Set-Content -LiteralPath (Join-Path $dist 'BUILD-INFO.txt') -Value $buildInfo -Encoding utf8

$zip = Join-Path $distRoot ('Notepad++-local-' + $Platform.ToLower() + '.zip')
if (Test-Path -LiteralPath $zip) {
    Remove-Item -LiteralPath $zip -Force
}
Compress-Archive -Path (Join-Path $dist '*') -DestinationPath $zip -Force

$hash = Get-FileHash -Algorithm SHA256 -LiteralPath $zip
$hashFile = Join-Path $distRoot 'SHA256.txt'
Set-Content -LiteralPath $hashFile -Value ("{0}  {1}" -f $hash.Hash, (Split-Path -Leaf $zip)) -Encoding ascii

Write-Host "Built: $exe"
Write-Host "Portable folder: $dist"
Write-Host "Zip: $zip"
Write-Host "SHA256: $hashFile"
