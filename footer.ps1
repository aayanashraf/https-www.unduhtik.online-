param([switch]$Apply)
Set-Location $PSScriptRoot
$utf8 = New-Object Text.UTF8Encoding($false)
$root = (Get-Location).Path
function U([string]$s) { [string][regex]::Unescape($s) }
$HEAD = @{
 'id'=@('Panduan','Artikel','Informasi')
 'en'=@('Guides','Articles','Information')
 'ar'=@((U '\u0627\u0644\u0623\u062f\u0644\u0629'),(U '\u0627\u0644\u0645\u0642\u0627\u0644\u0627\u062a'),(U '\u0645\u0639\u0644\u0648\u0645\u0627\u062a'))
 'es'=@((U 'Gu\u00edas'),(U 'Art\u00edculos'),(U 'Informaci\u00f3n'))
 'fr'=@('Guides','Articles','Informations')
 'hi'=@((U '\u0917\u093e\u0907\u0921'),(U '\u0932\u0947\u0916'),(U '\u091c\u093e\u0928\u0915\u093e\u0930\u0940'))
 'ms'=@('Panduan','Artikel','Maklumat')
 'pt'=@('Guias','Artigos',(U 'Informa\u00e7\u00f5es'))
 'th'=@((U '\u0e04\u0e39\u0e48\u0e21\u0e37\u0e2d'),(U '\u0e1a\u0e17\u0e04\u0e27\u0e32\u0e21'),(U '\u0e02\u0e49\u0e2d\u0e21\u0e39\u0e25'))
 'tr'=@('Rehberler','Makaleler','Bilgi')
 'vi'=@((U 'H\u01b0\u1edbng d\u1eabn'),(U 'B\u00e0i vi\u1ebft'),(U 'Th\u00f4ng tin'))
}
$arPrivacy = U '\u0633\u064a\u0627\u0633\u0629 \u0627\u0644\u062e\u0635\u0648\u0635\u064a\u0629'
$arDmca = U '\u0625\u062e\u0644\u0627\u0621 \u0645\u0633\u0624\u0648\u0644\u064a\u0629 \u062d\u0642\u0648\u0642 \u0627\u0644\u0646\u0634\u0631'
$infoOrder = @('about','contact','privacy','terms','dmca')
$navRx = [regex]'(?s)(<nav class="footer-links"[^>]*>)(.*?)(</nav>)'
$aRx = [regex]'(?s)<a\s[^>]*?href="([^"]+)"[^>]*>(.*?)</a>'
$files = @(git ls-files "public/*.html" | Where-Object { $_ -notmatch 'before' })
$bk = Join-Path $root ("footer-backup-" + (Get-Date -Format "yyyyMMdd-HHmmss"))
if ($Apply) { "APPLY MODE. Backup: $bk" } else { "DRY-RUN: kuch likha nahi ja raha" }
$done = 0; $skip = @(); $warn = @(); $samples = @{}
foreach ($f in $files) {
  $path = Join-Path $root $f
  $t = [IO.File]::ReadAllText($path, $utf8)
  $lang = 'id'
  if ($f -match '^public/([a-z]{2})/') { if ($HEAD.ContainsKey($Matches[1])) { $lang = $Matches[1] } }
  $ft = [regex]::Match($t,'(?s)<footer.*?</footer>').Value
  if ($ft -eq '' -or $ft -match 'footer-group' -or $ft -notmatch 'footer-brand' -or $navRx.Matches($ft).Count -ne 1) { $skip += $f; continue }
  $nm = $navRx.Match($ft)
  $items = @(); $seen = @{}
  foreach ($m in $aRx.Matches($nm.Groups[2].Value)) {
    $h = $m.Groups[1].Value
    if ($seen.ContainsKey($h)) { continue }
    $seen[$h] = 1
    $inner = $m.Groups[2].Value
    $new = [regex]::Replace($inner,'\s*\([A-Za-z][A-Za-z ]*\)\s*$','')
    if ($lang -eq 'ar') {
      if ($h -match 'privacy\.html$' -and $new -match 'Kebijakan') { $new = $arPrivacy }
      if ($h -match 'dmca\.html$' -and $new -match 'Penolakan') { $new = $arDmca }
    }
    $tag = $m.Value.Replace('>' + $inner + '</a>', '>' + $new + '</a>')
    $cat = 'guide'
    if ($h -match '(^|/)(about|contact|privacy|terms|dmca)\.html$') { $cat = 'info' }
    elseif ($h -match '/blog/') { $cat = 'art' }
    $ord = 0
    if ($cat -eq 'info') { $ord = [array]::IndexOf($infoOrder, ($h -replace '^.*/','' -replace '\.html$','')) }
    $items += [pscustomobject]@{ H=$h; Tag=$tag; C=$cat; O=$ord }
  }
  if ($items.Count -eq 0) { $skip += $f; continue }
  $blocks = @()
  $defs = @(@('guide',0),@('art',1),@('info',2))
  foreach ($pair in $defs) {
    $set = @($items | Where-Object { $_.C -eq $pair[0] })
    if ($pair[0] -eq 'info') { $set = @($set | Sort-Object O) }
    if ($set.Count -eq 0) { continue }
    $lines = ($set | ForEach-Object { '          ' + $_.Tag }) -join "`n"
    $blocks += ("        <div class=`"footer-group`">`n          <h3>" + $HEAD[$lang][$pair[1]] + "</h3>`n" + $lines + "`n        </div>")
  }
  $newNav = $nm.Groups[1].Value + "`n" + ($blocks -join "`n") + "`n      " + $nm.Groups[3].Value
  $newFt = $ft.Replace($nm.Value, $newNav)
  $out = $t.Replace($ft, $newFt)
  $after = @($aRx.Matches($navRx.Match($newFt).Groups[2].Value) | ForEach-Object { $_.Groups[1].Value })
  $lost = @($seen.Keys | Where-Object { $after -notcontains $_ })
  $seoB = ([regex]::Matches($t,'<link rel="(canonical|alternate)"[^>]*>') | ForEach-Object { $_.Value }) -join ''
  $seoA = ([regex]::Matches($out,'<link rel="(canonical|alternate)"[^>]*>') | ForEach-Object { $_.Value }) -join ''
  if ($lost.Count -gt 0 -or $seoB -ne $seoA -or $out.Contains([string][char]0xFFFD)) { $warn += "$f lost=$($lost -join ',') seoSame=$($seoB -eq $seoA)"; continue }
  if ($f -eq 'public/en/index.html' -or $f -eq 'public/ar/index.html' -or $f -eq 'public/vi/blog/index.html') { $samples[$f] = $newNav }
  $done++
  if ($Apply) {
    $d = Join-Path $bk $f
    New-Item -ItemType Directory -Force -Path (Split-Path $d) | Out-Null
    Copy-Item -LiteralPath $path -Destination $d
    if ((Get-Item $path).Length -ne (Get-Item $d).Length) { throw "Backup mismatch: $f. STOP." }
    [IO.File]::WriteAllText($path, $out, $utf8)
  }
}
"Badlenge/badle: $done | skip: $($skip.Count) | warning: $($warn.Count)"
"--- WARNING ---"; $warn | Select-Object -First 5
foreach ($k in $samples.Keys) { "=== sample: $k ==="; $samples[$k] }