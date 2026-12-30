# Sync shared UI files from cursor-sites-shared into consuming projects.

$ErrorActionPreference = 'Stop'
$sharedRoot = Split-Path -Parent $PSScriptRoot
$uiSource = Join-Path $sharedRoot 'ui'
$sitesRoot = Split-Path -Parent $sharedRoot

# Copy a text file as UTF-8 without a BOM. Refuses UTF-16 or other non-UTF-8 sources,
# because GitHub Pages serves everything as UTF-8 and a UTF-16 .js file fails to parse.
function Copy-Utf8File {
    param([string]$Source, [string]$Dest)
    $bytes = [IO.File]::ReadAllBytes($Source)
    if ($bytes -contains 0) {
        throw "Refusing to sync ${Source}: it contains NUL bytes (probably UTF-16). Convert it to UTF-8 first."
    }
    $start = 0
    if ($bytes.Length -ge 3 -and $bytes[0] -eq 0xEF -and $bytes[1] -eq 0xBB -and $bytes[2] -eq 0xBF) { $start = 3 }
    $strict = New-Object Text.UTF8Encoding($false, $true)
    try {
        $text = $strict.GetString($bytes, $start, $bytes.Length - $start)
    } catch {
        throw "Refusing to sync ${Source}: it is not valid UTF-8."
    }
    [IO.File]::WriteAllText($Dest, $text, (New-Object Text.UTF8Encoding $false))
}

function Sync-Pair {
    param(
        [string]$ProjectName,
        [string]$JsName,
        [string]$CssName
    )
    $project = Join-Path $sitesRoot $ProjectName
    if (-not (Test-Path $project)) {
        Write-Warning "Skipping missing project: $ProjectName"
        return
    }
    $jsDest = Join-Path $project "assets\js\utils\$JsName"
    $cssDest = Join-Path $project "assets\css\$CssName"
    $jsDir = Split-Path -Parent $jsDest
    $cssDir = Split-Path -Parent $cssDest
    if (-not (Test-Path $jsDir)) { New-Item -ItemType Directory -Path $jsDir -Force | Out-Null }
    if (-not (Test-Path $cssDir)) { New-Item -ItemType Directory -Path $cssDir -Force | Out-Null }
    Copy-Utf8File (Join-Path $uiSource $JsName) $jsDest
    Copy-Utf8File (Join-Path $uiSource $CssName) $cssDest
    Write-Host "Synced $JsName -> $ProjectName"
}

# Brief message
$briefTargets = @(
    'theGolfApp', 'BGS', 'Splitify', 'theConfessional', 'Edison', 'FamilyTree',
    'Scrabble', 'ierne-snooker', 'CrossGunsSnooker', 'ierne-tennis', 'Stomper', 'ZarleyBooks', 'Alex'
)
foreach ($name in $briefTargets) {
    Sync-Pair -ProjectName $name -JsName 'brief-message.js' -CssName 'brief-message.css'
}

# Confirm dialog. FamilyTree is left out: it still uses the sheet-based ConfirmDialog.show(title, message, label, onYes)
$confirmTargets = @('BGS', 'ierne-tennis', 'ZarleyBooks', 'Alex', 'CrossGunsSnooker')
foreach ($name in $confirmTargets) {
    Sync-Pair -ProjectName $name -JsName 'confirm-dialog.js' -CssName 'confirm-dialog.css'
}

# Working indicator. The shared JS keeps the SplitifyWorking alias for Splitify's older call sites
$workingTargets = @('Splitify', 'ierne-tennis', 'Edison', 'ZarleyBooks', 'Alex', 'Stomper', 'FamilyTree')
foreach ($name in $workingTargets) {
    Sync-Pair -ProjectName $name -JsName 'working-indicator.js' -CssName 'working-indicator.css'
}

# JP logo: "Created by" footer logo that replays its animation when tapped (spec: jp-logo/JP_LOGO.md)
function Sync-JpLogo {
    param([string]$ProjectName)
    $project = Join-Path $sitesRoot $ProjectName
    if (-not (Test-Path $project)) {
        Write-Warning "Skipping missing project: $ProjectName"
        return
    }
    $src = Join-Path $sharedRoot 'jp-logo'
    $copies = @(
        @{ From = 'jpLogo-white-rotated-2000.png'; To = 'assets\icons\jpLogo-white-rotated-2000.png'; Binary = $true },
        @{ From = 'jpLogo-animated.svg'; To = 'assets\icons\jpLogo-animated.svg'; Binary = $false },
        @{ From = 'jp-logo.js'; To = 'assets\js\components\jp-logo.js'; Binary = $false },
        @{ From = 'jp-logo.css'; To = 'assets\css\jp-logo.css'; Binary = $false }
    )
    foreach ($c in $copies) {
        $dest = Join-Path $project $c.To
        $dir = Split-Path -Parent $dest
        if (-not (Test-Path $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
        if ($c.Binary) { Copy-Item -LiteralPath (Join-Path $src $c.From) -Destination $dest -Force }
        else { Copy-Utf8File (Join-Path $src $c.From) $dest }
    }
    Write-Host "Synced JP logo -> $ProjectName"
}

$jpLogoTargets = @(
    'Stomper', 'BGS', 'theGolfApp', 'ierne-snooker', 'ierne-tennis', 'CrossGunsSnooker', 'FamilyTree', 'theConfessional', 'ZarleyBooks', 'Alex'
)
foreach ($name in $jpLogoTargets) {
    Sync-JpLogo -ProjectName $name
}

# Feedback reports: report button, dialog and screenshot library (spec: feedback/FEEDBACK_REPORT.md).
# Each app keeps its own settings in assets/js/config/feedback-config.js, which is not synced.
function Sync-Feedback {
    param([string]$ProjectName)
    $project = Join-Path $sitesRoot $ProjectName
    if (-not (Test-Path $project)) {
        Write-Warning "Skipping missing project: $ProjectName"
        return
    }
    $src = Join-Path $sharedRoot 'feedback'
    $copies = @(
        @{ From = 'feedback-report.js'; To = 'assets\js\components\feedback-report.js' },
        @{ From = 'feedback-report.css'; To = 'assets\css\feedback-report.css' },
        @{ From = 'modern-screenshot.js'; To = 'assets\js\vendor\modern-screenshot.js' }
    )
    foreach ($c in $copies) {
        $dest = Join-Path $project $c.To
        $dir = Split-Path -Parent $dest
        if (-not (Test-Path $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
        Copy-Utf8File (Join-Path $src $c.From) $dest
    }
    Write-Host "Synced feedback report -> $ProjectName"
}

$feedbackTargets = @('Alex', 'Stomper', 'theGolfApp', 'FamilyTree', 'BGS', 'ierne-snooker', 'CrossGunsSnooker', 'theConfessional', 'ierne-tennis', 'Quizgame')
foreach ($name in $feedbackTargets) {
    Sync-Feedback -ProjectName $name
}

Write-Host 'Done.'
