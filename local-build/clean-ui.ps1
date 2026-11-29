param(
    [string]$RepoRoot = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
)

$ErrorActionPreference = 'Stop'

function Read-Text([string]$Path) {
    return [System.IO.File]::ReadAllText($Path)
}

function Write-Text([string]$Path, [string]$Text) {
    [System.IO.File]::WriteAllText($Path, $Text, [System.Text.UTF8Encoding]::new($false))
}

# About dialog source: remove every active or commented-out link wiring line.
# The public fork should not retain historical external-link comments either.
$aboutDlg = Join-Path $RepoRoot 'PowerEditor\src\WinControls\AboutDlg\AboutDlg.cpp'
$text = Read-Text $aboutDlg
$text = [regex]::Replace($text, '(?m)^[ \t]*(?://[ \t]*)?_pageLink\.create.*(?:\r?\n|$)', '')
$text = [regex]::Replace($text, '(?m)^[ \t]*(?://[ \t]*)?_emailLink\.create.*(?:\r?\n|$)', '')
Write-Text $aboutDlg $text

# About dialog resource: replace the active external homepage label with a
# neutral local-build label.
$rc = Join-Path $RepoRoot 'PowerEditor\src\Notepad_plus.rc'
$text = Read-Text $rc
$text = [regex]::Replace(
    $text,
    'LTEXT\s+"Home:",IDC_STATIC,21,58,47,8',
    'LTEXT "Build:",IDC_STATIC,21,58,47,8'
)
$text = [regex]::Replace(
    $text,
    'LTEXT\s+"https://notepad-plus-plus\.org/",IDC_HOME_ADDR,50,57,126,10',
    'LTEXT "Local build",IDC_HOME_ADDR,50,57,126,10'
)

# Remove comment-only lines inside the About dialog resource block. This
# clears historical labels without touching the compiled controls.
$aboutStart = [regex]::Match($text, 'IDD_ABOUTBOX\s+DIALOGEX')
if (-not $aboutStart.Success) {
    throw 'Could not locate IDD_ABOUTBOX in Notepad_plus.rc.'
}
$tail = $text.Substring($aboutStart.Index)
$begin = [regex]::Match($tail, '(?m)^[ \t]*BEGIN\b')
if (-not $begin.Success) {
    throw 'Could not locate BEGIN of IDD_ABOUTBOX.'
}
$bodyStart = $aboutStart.Index + $begin.Index + $begin.Length
$afterBegin = $text.Substring($bodyStart)
$end = [regex]::Match($afterBegin, '(?m)^[ \t]*END\b')
if (-not $end.Success) {
    throw 'Could not locate END of IDD_ABOUTBOX.'
}
$bodyEnd = $bodyStart + $end.Index
$body = $text.Substring($bodyStart, $bodyEnd - $bodyStart)
$cleanBody = [regex]::Replace($body, '(?m)^[ \t]*//.*(?:\r?\n|$)', '')
$text = $text.Substring(0, $bodyStart) + $cleanBody + $text.Substring($bodyEnd)
Write-Text $rc $text

# Fail loudly if upstream changed the About dialog layout in a way that
# would silently leave an active or commented external link behind.
$aboutAfter = Read-Text $aboutDlg
if ($aboutAfter -match '(?m)^[ \t]*(?://[ \t]*)?_(pageLink|emailLink)\.create') {
    throw 'AboutDlg.cpp still contains a _pageLink.create or _emailLink.create line.'
}
$rcAfter = Read-Text $rc
if ($rcAfter -notmatch 'LTEXT "Local build",IDC_HOME_ADDR') {
    throw 'Notepad_plus.rc does not contain the expected neutral IDC_HOME_ADDR label.'
}
$aboutBlock = [regex]::Match($rcAfter, '(?s)IDD_ABOUTBOX\s+DIALOGEX.*?^[ \t]*BEGIN\b.*?\r?\n(.*?)^[ \t]*END\b', [System.Text.RegularExpressions.RegexOptions]::Multiline)
if ($aboutBlock.Success -and ($aboutBlock.Groups[1].Value -match '(?m)^[ \t]*//')) {
    throw 'Notepad_plus.rc About block still contains comment lines.'
}

Write-Host 'UI cleanup applied.'
