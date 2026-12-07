# Daily ad chart, data only (RULES.md, 2026-12-02). Python is not installed on this PC, so this uses
# Windows' built-in graphics instead of make_chart.py.
# Usage: powershell -NoProfile -ExecutionPolicy Bypass -File make_chart.ps1 -Data <chart-data.json> -Out <chart-<date>.png>
# JSON (UTF-8):
# { "date": "3 Dec",
#   "ads":    [ { "title": "AD-07  <coffee product> (Facebook)", "noreply": 0, "replied": 0, "serious": 0,
#                 "order": 0, "newest": "2 Dec", "ended": false } ],
#   "notads": [ { "title": "Website", "noreply": 0, "replied": 0, "serious": 0, "order": 0, "newest": "2 Dec" } ],
#   "footer": [ "data-limit line" ] }
# Counts are for the last 14 days; each lead sits in one segment only (its furthest stage).
# List running ads first, then ended ones. No names or phone numbers in any field.
param([Parameter(Mandatory)][string]$Data, [Parameter(Mandatory)][string]$Out)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
$d = Get-Content -LiteralPath $Data -Raw -Encoding UTF8 | ConvertFrom-Json
$ads = @($d.ads); $notads = @($d.notads | Where-Object { $_ }); $footer = @($d.footer | Where-Object { $_ })

# Privacy check on every field. ISO dates (2026-12-03) are removed first, since they look like
# long digit runs too.
$all = ($d | ConvertTo-Json -Depth 5) -replace '\b\d{4}-\d{2}-\d{2}\b', ''
if ($all -match '\+?\d[\d\s-]{7,}\d') { throw "Something looks like a phone number: $($Matches[0])" }
# Data only, no advice. Checked on the text we write (date, footer, "newest"), not on ad titles,
# because an ad or product name can contain words like "Keep" or "Best".
$ourText = (@($d.date) + $footer + @(($ads + $notads) | ForEach-Object { $_.newest })) -join "`n"
if ($ourText -match '(?i)\b(keep|stop|watch|fix|best|worst|recommend\w*|should)\b') { throw "Advice word not allowed: $($Matches[0])" }

$W = 1080; $rowH = 164; $top = 240; $gap = $(if ($notads.Count) { 76 } else { 0 })
$H = $top + $rowH * ($ads.Count + $notads.Count) + $gap + 40 + 44 * $footer.Count
$bmp = New-Object System.Drawing.Bitmap $W, $H
$gx = [System.Drawing.Graphics]::FromImage($bmp)
$gx.SmoothingMode = 'AntiAlias'; $gx.TextRenderingHint = 'AntiAliasGridFit'
$gx.Clear([System.Drawing.ColorTranslator]::FromHtml('#fcfcfb'))
function New-Brush($hex) { New-Object System.Drawing.SolidBrush ([System.Drawing.ColorTranslator]::FromHtml($hex)) }
function New-Font($size, $style='Regular') { New-Object System.Drawing.Font 'Segoe UI', $size, ([System.Drawing.FontStyle]$style), ([System.Drawing.GraphicsUnit]::Pixel) }
function Get-Fit($text, $size, $style, $room) {
  $s = $size
  while ($s -gt 18 -and $gx.MeasureString($text, (New-Font $s $style)).Width -gt $room) { $s-- }
  New-Font $s $style
}
$ink = New-Brush '#0b0b0b'; $ink2 = New-Brush '#52514e'; $white = New-Brush '#ffffff'; $rule = New-Brush '#e4e3df'
# one blue sequence, darker = further along (colour-blind safe by lightness)
$seq = @(
  @{k='noreply'; label='No reply'; fill='#cfe0f7'; text=$ink},
  @{k='replied'; label='Replied';  fill='#6da7ec'; text=$ink},
  @{k='serious'; label='Serious';  fill='#1f66c1'; text=$white},
  @{k='order';   label='Order';    fill='#0a2a57'; text=$white})

$title = "Leads by ad, last 14 days (as of $($d.date))"
$gx.DrawString($title, (Get-Fit $title 54 'Bold' 1010), $ink, 34, 34)
$x = 40
foreach ($s in $seq) {
  $gx.FillRectangle((New-Brush $s.fill), [single]$x, 148, 34, 34)
  $gx.DrawString($s.label, (New-Font 30), $ink, [single]($x + 42), 144)
  $x += 42 + $gx.MeasureString($s.label, (New-Font 30)).Width + 34
}

$totals = @($ads + $notads) | ForEach-Object { $_.noreply + $_.replied + $_.serious + $_.order }
$max = [math]::Max(1, ($totals | Measure-Object -Maximum).Maximum)
$barMax = 950.0

function Add-Row($a, $y) {
  $gx.FillRectangle($rule, 40, $y, 1000, 2)
  $ended = [bool]$a.ended
  $head = $(if ($ended) { $ink2 } else { $ink })
  $name = $a.title + $(if ($ended) { '  (ended)' } else { '' })
  $gx.DrawString($name, (Get-Fit $name 33 'Bold' 1000), $head, 36, $y + 12)
  $bx = 40.0; $by = $y + 62; $n = 0
  foreach ($s in $seq) {
    $v = [int]$a.($s.k); $n += $v
    if ($v -le 0) { continue }
    $w = [math]::Max(14, $barMax * $v / $max)
    $alpha = $(if ($ended) { 120 } else { 255 })
    $c = [System.Drawing.Color]::FromArgb($alpha, [System.Drawing.ColorTranslator]::FromHtml($s.fill))
    $gx.FillRectangle((New-Object System.Drawing.SolidBrush $c), [single]$bx, [single]$by, [single]$w, 40)
    $f = New-Font 26 'Bold'; $sz = $gx.MeasureString([string]$v, $f)
    if ($w -ge $sz.Width) {
      $tb = $(if ($ended) { $ink } else { $s.text })
      $gx.DrawString([string]$v, $f, $tb, [single]($bx + ($w - $sz.Width)/2), [single]($by + 2))
    }
    $bx += $w + 3
  }
  if ($n -eq 0) { $gx.FillRectangle($rule, 40, $by, 4, 40) }
  $dot = " $([char]0x00B7) "
  # numbers are "<14 days> (<all time>)" when the all-time fields are given
  $aL = $(if ($null -ne $a.allLeads) { " ($($a.allLeads))" } else { '' })
  $aS = $(if ($null -ne $a.allSerious) { " ($($a.allSerious))" } else { '' })
  $aO = $(if ($null -ne $a.allOrder) { " ($($a.allOrder))" } else { '' })
  $parts = @(("{0}{1} lead{2}" -f $n, $aL, $(if ($n -eq 1 -and -not $aL) {''} else {'s'})), "$([int]$a.serious)$aS serious")
  if ([int]$a.order -gt 0 -or $aO -match '[1-9]') { $parts += "$($a.order)$aO order$(if ($a.order -ne 1) {'s'})" }
  $parts += "newest lead $(if ($a.newest) { $a.newest } else { 'none' })"
  $line = $parts -join $dot
  $gx.DrawString($line, (Get-Fit $line 29 'Regular' 1000), $head, 38, $y + 112)
}

$y = $top
foreach ($a in $ads) { Add-Row $a $y; $y += $rowH }
if ($notads.Count) {
  $gx.FillRectangle($rule, 40, $y, 1000, 2)
  $gx.DrawString('Not from an ad', (New-Font 31 'Bold'), $ink2, 36, $y + 18)
  $y += $gap
  foreach ($a in $notads) { Add-Row $a $y; $y += $rowH }
}
$gx.FillRectangle($rule, 40, $y, 1000, 2)
$fy = $y + 18
foreach ($t in $footer) { $gx.DrawString($t, (Get-Fit $t 27 'Regular' 1000), $ink2, 38, $fy); $fy += 44 }
$bmp.Save($Out, [System.Drawing.Imaging.ImageFormat]::Png); $gx.Dispose(); $bmp.Dispose()
"saved $Out"
