$ErrorActionPreference = 'Stop'
$Root = $PSScriptRoot
$Public = Join-Path $Root 'public'
$Svg = Join-Path $Public 'favicon.svg'
$Ico = Join-Path $Public 'favicon.ico'

if (-not (Test-Path $Public)) { throw "public folder not found: $Public" }
if (-not (Test-Path $Svg) -or -not (Test-Path $Ico)) { throw 'favicon.svg / favicon.ico missing. Extract the whole patch ZIP into the project root first.' }

$stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
$BackupRoot = Join-Path (Split-Path $Root -Parent) "unduhtik-favicon-backup-$stamp"
New-Item -ItemType Directory -Path $BackupRoot -Force | Out-Null

$files = Get-ChildItem -Path $Public -Recurse -File -Filter '*.html'
$updated = 0
$skipped = 0
foreach ($file in $files) {
    $bytes = [System.IO.File]::ReadAllBytes($file.FullName)
    $hasBom = $bytes.Length -ge 3 -and $bytes[0] -eq 0xEF -and $bytes[1] -eq 0xBB -and $bytes[2] -eq 0xBF
    $encoding = New-Object System.Text.UTF8Encoding($hasBom)
    $html = [System.IO.File]::ReadAllText($file.FullName, [System.Text.Encoding]::UTF8)

    # Remove only browser favicon declarations; keep apple-touch-icon and manifest links unchanged.
    $clean = [regex]::Replace($html, '(?is)<link\b(?=[^>]*\brel\s*=\s*["''](?:shortcut\s+)?icon["''])[^>]*>\s*', '')
    $links = "`r`n<link rel=`"icon`" type=`"image/svg+xml`" href=`"/favicon.svg?v=3`" />`r`n<link rel=`"icon`" type=`"image/x-icon`" href=`"/favicon.ico?v=3`" />`r`n"
    if ($clean -notmatch '(?i)</head\s*>') { throw "No </head> found in $($file.FullName); stopped without changing this file." }
    $newHtml = [regex]::Replace($clean, '(?i)</head\s*>', [System.Text.RegularExpressions.MatchEvaluator]{ param($m) $links + $m.Value }, 1)

    if ($newHtml -ne $html) {
        $relative = $file.FullName.Substring($Public.Length).TrimStart('\','/')
        $backup = Join-Path $BackupRoot $relative
        $backupDir = Split-Path $backup -Parent
        New-Item -ItemType Directory -Path $backupDir -Force | Out-Null
        Copy-Item -LiteralPath $file.FullName -Destination $backup
        [System.IO.File]::WriteAllText($file.FullName, $newHtml, $encoding)
        $updated++
    } else { $skipped++ }
}

Write-Host "HTML pages scanned: $($files.Count)" -ForegroundColor Cyan
Write-Host "HTML pages updated: $updated" -ForegroundColor Green
Write-Host "Unchanged pages: $skipped" -ForegroundColor Gray
Write-Host "Backup created outside project: $BackupRoot" -ForegroundColor Yellow
Write-Host 'Favicon is icon-only; the UnduhTik wordmark/header text is untouched.' -ForegroundColor Green
