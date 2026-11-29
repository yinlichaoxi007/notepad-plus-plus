param(
    [string]$Repo = 'yinlichaoxi007/notepad-plus-plus',
    [string]$InstallDir = (Join-Path $PSScriptRoot '..\dist\Notepad++-local-x64'),
    [string]$AssetName = 'Notepad++-local-x64.zip',
    [string]$HashAssetName = 'SHA256.txt',
    [string]$Token = $env:GITHUB_TOKEN,
    [switch]$IncludePrerelease,
    [switch]$CheckOnly
)

$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'

$headers = @{
    'User-Agent' = 'NotepadPlusPlusLocalUpdater'
    'Accept'     = 'application/vnd.github+json'
}
if ($Token) {
    $headers['Authorization'] = "Bearer $Token"
}

function Get-Release {
    if ($IncludePrerelease) {
        $url = "https://api.github.com/repos/$Repo/releases?per_page=10"
        $releases = Invoke-RestMethod -Uri $url -Headers $headers
        return $releases | Where-Object { -not $_.draft } | Select-Object -First 1
    }
    return Invoke-RestMethod -Uri "https://api.github.com/repos/$Repo/releases/latest" -Headers $headers
}

try {
    $release = Get-Release
}
catch {
    $status = $null
    if ($_.Exception.Response -and $_.Exception.Response.StatusCode) {
        $status = [int]$_.Exception.Response.StatusCode
    }
    if ($status -eq 404) {
        throw "No published release found for $Repo. Create a GitHub Release with $AssetName and $HashAssetName first."
    }
    throw "Could not read GitHub releases for $Repo. Check the repo name, network, or token. $($_.Exception.Message)"
}

if (-not $release) {
    throw "No published release found for $Repo."
}

$asset = $release.assets | Where-Object { $_.name -eq $AssetName } | Select-Object -First 1
if (-not $asset) {
    throw "Release $($release.tag_name) does not contain asset $AssetName."
}

if ($CheckOnly) {
    [pscustomobject]@{
        Release     = $release.tag_name
        Name        = $release.name
        Published   = $release.published_at
        Asset       = $asset.name
        Size        = $asset.size
        DownloadUrl = $asset.browser_download_url
    } | Format-List
    return
}

$install = [System.IO.Path]::GetFullPath($InstallDir)
$running = Get-Process -Name 'notepad++' -ErrorAction SilentlyContinue
if ($running) {
    throw 'Notepad++ is running. Close it before updating so the executable can be replaced.'
}

$tmpRoot = Join-Path $env:TEMP ('npp-update-' + [guid]::NewGuid().ToString('N'))
$zipPath = Join-Path $tmpRoot $AssetName
$staging = Join-Path $tmpRoot 'staging'
New-Item -ItemType Directory -Path $tmpRoot, $staging -Force | Out-Null

$hadInstall = Test-Path -LiteralPath $install
$backup = "$install.bak-$(Get-Date -Format 'yyyyMMdd-HHmmss')"

try {
    Write-Host "Downloading $($release.tag_name) / $AssetName ..."
    Invoke-WebRequest -Uri $asset.browser_download_url -OutFile $zipPath -Headers $headers

    $expectedHash = $null
    if ($asset.digest -and $asset.digest -match '^sha256:([0-9a-fA-F]{64})$') {
        $expectedHash = $Matches[1].ToUpperInvariant()
    }
    else {
        $hashAsset = $release.assets | Where-Object { $_.name -eq $HashAssetName } | Select-Object -First 1
        if (-not $hashAsset) {
            throw "Release $($release.tag_name) has no $HashAssetName and no asset digest."
        }
        $hashPath = Join-Path $tmpRoot $HashAssetName
        Invoke-WebRequest -Uri $hashAsset.browser_download_url -OutFile $hashPath -Headers $headers
        $hashLine = (Get-Content -LiteralPath $hashPath -Raw).Trim()
        if ($hashLine -notmatch '([0-9a-fA-F]{64})') {
            throw "Could not parse SHA256 from $HashAssetName."
        }
        $expectedHash = $Matches[1].ToUpperInvariant()
    }

    $actualHash = (Get-FileHash -Algorithm SHA256 -LiteralPath $zipPath).Hash.ToUpperInvariant()
    if ($actualHash -ne $expectedHash) {
        throw "SHA256 mismatch. Expected $expectedHash, got $actualHash."
    }
    Write-Host "SHA256 verified: $actualHash"

    Expand-Archive -LiteralPath $zipPath -DestinationPath $staging -Force
    if (-not (Test-Path -LiteralPath (Join-Path $staging 'notepad++.exe'))) {
        throw 'Downloaded archive does not contain notepad++.exe at its root.'
    }

    if ($hadInstall) {
        Write-Host "Backing up $install -> $backup"
        Copy-Item -LiteralPath $install -Destination $backup -Recurse -Force
        Write-Host "Applying update over $install (config/session/plugins are preserved) ..."
        Get-ChildItem -LiteralPath $staging -Force | Copy-Item -Destination $install -Recurse -Force
    }
    else {
        Write-Host "Creating $install ..."
        New-Item -ItemType Directory -Path $install -Force | Out-Null
        Get-ChildItem -LiteralPath $staging -Force | Copy-Item -Destination $install -Recurse -Force
    }

    if (-not (Test-Path -LiteralPath (Join-Path $install 'notepad++.exe'))) {
        throw 'Update finished but notepad++.exe is missing.'
    }

    Write-Host "Updated to $($release.tag_name)."
    Write-Host "Install: $install"
    if ($hadInstall) {
        Write-Host "Backup:  $backup"
    }
}
catch {
    Write-Host "Update failed: $($_.Exception.Message)"
    if ($hadInstall -and (Test-Path -LiteralPath $backup)) {
        Write-Host "Restoring backup from $backup ..."
        if (Test-Path -LiteralPath $install) {
            Remove-Item -LiteralPath $install -Recurse -Force
        }
        Move-Item -LiteralPath $backup -Destination $install
    }
    elseif (-not $hadInstall -and (Test-Path -LiteralPath $install)) {
        Remove-Item -LiteralPath $install -Recurse -Force
    }
    throw
}
finally {
    if (Test-Path -LiteralPath $tmpRoot) {
        Remove-Item -LiteralPath $tmpRoot -Recurse -Force -ErrorAction SilentlyContinue
    }
}
