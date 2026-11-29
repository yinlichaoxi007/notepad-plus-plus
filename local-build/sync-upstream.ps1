param(
    [string]$RepoRoot = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path,
    [string]$Upstream = 'upstream',
    [string]$UpstreamBranch = 'master',
    [string]$CleanBranch = 'clean',
    [switch]$SkipBuild,
    [switch]$Push
)

$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $true

$RepoRoot = (Resolve-Path $RepoRoot).Path
Push-Location $RepoRoot
try {
    $status = & git status --porcelain
    if ($LASTEXITCODE -ne 0) {
        throw "git status failed with exit code $LASTEXITCODE"
    }
    if ($status) {
        throw 'Working tree is not clean. Commit or stash your changes before syncing.'
    }

    Write-Host "Fetching $Upstream/$UpstreamBranch ..."
    & git fetch $Upstream $UpstreamBranch
    if ($LASTEXITCODE -ne 0) {
        throw "git fetch failed with exit code $LASTEXITCODE"
    }

    Write-Host "Switching to $CleanBranch ..."
    & git switch $CleanBranch
    if ($LASTEXITCODE -ne 0) {
        throw "git switch failed with exit code $LASTEXITCODE"
    }

    Write-Host "Rebasing $CleanBranch onto $Upstream/$UpstreamBranch ..."
    & git rebase "$Upstream/$UpstreamBranch"
    if ($LASTEXITCODE -ne 0) {
        throw "Rebase stopped. Resolve conflicts, run 'git rebase --continue', then rerun this script."
    }

    & (Join-Path $PSScriptRoot 'clean-ui.ps1') -RepoRoot $RepoRoot

    # If upstream changed the About dialog layout, re-apply the cleanup as a
    # small follow-up commit instead of leaving a dirty working tree.
    $postClean = & git status --porcelain
    if ($postClean) {
        Write-Host 'Upstream layout changed; recording re-applied cleanup ...'
        & git add -A
        if ($LASTEXITCODE -ne 0) {
            throw "git add failed with exit code $LASTEXITCODE"
        }
        & git commit -m 'Re-apply local clean UI after upstream sync'
        if ($LASTEXITCODE -ne 0) {
            throw "git commit failed with exit code $LASTEXITCODE"
        }
    }

    if ($Push) {
        Write-Host "Pushing $CleanBranch to origin (force-with-lease) ..."
        & git push --force-with-lease origin $CleanBranch
        if ($LASTEXITCODE -ne 0) {
            throw "git push failed with exit code $LASTEXITCODE"
        }
    }

    if (-not $SkipBuild) {
        & (Join-Path $PSScriptRoot 'build-clean.ps1') -RepoRoot $RepoRoot
    }
}
finally {
    Pop-Location
}
