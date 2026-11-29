param(
    [string]$RepoRoot = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path,
    [string]$OutputDir = '',
    [string]$MSBuild = '',
    [string]$PlatformToolset = '',
    [string]$NuGet = ''
)

$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $true

$RepoRoot = (Resolve-Path $RepoRoot).Path
$nppDir = Join-Path $PSScriptRoot 'context-menu\nppShell'
$project = Join-Path $nppDir 'NppShell.vcxproj'
$packagesConfig = Join-Path $nppDir 'packages.config'
$packagesDir = Join-Path $nppDir 'packages'
$dll = Join-Path $nppDir 'x64\Release\NppShell.x64.dll'

if (-not $OutputDir) {
    $OutputDir = Join-Path $RepoRoot 'dist\context-menu'
}

function Find-MSBuild([string]$ExplicitPath) {
    if ($ExplicitPath -and (Test-Path -LiteralPath $ExplicitPath)) {
        return (Resolve-Path -LiteralPath $ExplicitPath).Path
    }

    $cmd = Get-Command msbuild -ErrorAction SilentlyContinue
    if ($cmd) {
        return $cmd.Source
    }

    $vswhere = Join-Path ${env:ProgramFiles(x86)} 'Microsoft Visual Studio\Installer\vswhere.exe'
    if (Test-Path -LiteralPath $vswhere) {
        $vsRoot = & $vswhere -latest -products * -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath
        if ($vsRoot) {
            $candidate = Join-Path $vsRoot 'MSBuild\Current\Bin\MSBuild.exe'
            if (Test-Path -LiteralPath $candidate) {
                return (Resolve-Path -LiteralPath $candidate).Path
            }
        }
    }

    throw 'MSBuild not found. Install Visual Studio C++ tools or pass -MSBuild <path>.'
}

function Find-VSRoot([string]$MSBuildPath) {
    $vswhere = Join-Path ${env:ProgramFiles(x86)} 'Microsoft Visual Studio\Installer\vswhere.exe'
    if (Test-Path -LiteralPath $vswhere) {
        $vsRoot = & $vswhere -latest -products * -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath
        if ($vsRoot) {
            return $vsRoot
        }
    }

    throw 'Visual Studio installation not found.'
}

function Find-NuGet([string]$ExplicitPath) {
    if ($ExplicitPath -and (Test-Path -LiteralPath $ExplicitPath)) {
        return (Resolve-Path -LiteralPath $ExplicitPath).Path
    }

    $cmd = Get-Command nuget -ErrorAction SilentlyContinue
    if ($cmd) {
        return $cmd.Source
    }

    $cached = Join-Path $env:TEMP 'nuget.exe'
    if (-not (Test-Path -LiteralPath $cached)) {
        Invoke-WebRequest -Uri 'https://dist.nuget.org/win-x86-commandline/latest/nuget.exe' -OutFile $cached
    }
    return $cached
}

$msbuildPath = Find-MSBuild $MSBuild
if (-not $PlatformToolset) {
    $vsRoot = Find-VSRoot $msbuildPath
    $msvcRoot = Join-Path $vsRoot 'VC\Tools\MSVC'
    $msvc = Get-ChildItem -LiteralPath $msvcRoot -Directory | Sort-Object Name | Select-Object -Last 1
    if (-not $msvc) {
        throw "No MSVC toolset found under $msvcRoot"
    }
    $PlatformToolset = if ($msvc.Name -like '14.5*') { 'v145' } else { 'v143' }
}

$nugetPath = Find-NuGet $NuGet
Write-Host "Restoring NppShell packages ..."
& $nugetPath restore $packagesConfig -PackagesDirectory $packagesDir
if ($LASTEXITCODE -ne 0) {
    throw "nuget restore failed with exit code $LASTEXITCODE"
}

Write-Host "Building NppShell x64 with $PlatformToolset ..."
& $msbuildPath $project /m /p:Configuration=Release /p:Platform=x64 /p:PlatformToolset=$PlatformToolset /v:minimal
if ($LASTEXITCODE -ne 0) {
    throw "MSBuild failed with exit code $LASTEXITCODE"
}
if (-not (Test-Path -LiteralPath $dll)) {
    throw "NppShell DLL not found: $dll"
}

New-Item -ItemType Directory -Path $OutputDir -Force | Out-Null
Copy-Item -LiteralPath $dll -Destination (Join-Path $OutputDir 'NppShell.dll') -Force
Write-Host "Context menu DLL: $(Join-Path $OutputDir 'NppShell.dll')"
