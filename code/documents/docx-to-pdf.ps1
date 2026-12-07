# Renders a quotation .docx (built from Staff B's template) to HTML and prints it to PDF with headless Edge.
# Keeps the template's look: header (logo + company text box), table shading, fonts, bold, colours, alignment.
# Without the template's header, footer or logo the page simply has none. -Keep leaves the
# intermediate HTML in %TEMP% for checking; otherwise it is deleted, since it holds the quote.
# Usage: powershell -NoProfile -File docx-to-pdf.ps1 -Docx quote.docx -Pdf quote.pdf [-Keep]
param([string]$Docx, [string]$Pdf, [switch]$Keep)
Add-Type -AssemblyName System.IO.Compression.FileSystem
$W = 'http://schemas.openxmlformats.org/wordprocessingml/2006/main'

function ReadEntry($zip, $name) { $e = $zip.GetEntry($name); if (-not $e) { return $null }; $r = New-Object IO.StreamReader($e.Open()); $t = $r.ReadToEnd(); $r.Close(); return $t }
$zip = [IO.Compression.ZipFile]::OpenRead($Docx)
$docXml = ReadEntry $zip 'word/document.xml'; $hdrXml = ReadEntry $zip 'word/header1.xml'; $ftrXml = ReadEntry $zip 'word/footer1.xml'; $styXml = ReadEntry $zip 'word/styles.xml'
$logo = $null
$img = $zip.GetEntry('word/media/image1.png')
if ($img) { $ms = New-Object IO.MemoryStream; $s = $img.Open(); $s.CopyTo($ms); $s.Close(); $logo = 'data:image/png;base64,' + [Convert]::ToBase64String($ms.ToArray()) }
$zip.Dispose()

# A missing part (no header, footer or styles) loads as an empty document.
function Load([string]$x) { if (-not $x) { $x = "<w:document xmlns:w='$W'/>" }; $d = New-Object Xml.XmlDocument; $d.PreserveWhitespace = $true; $d.LoadXml($x); return $d }
$doc = Load $docXml; $hdr = Load $hdrXml; $ftr = Load $ftrXml; $sty = Load $styXml
$ns = New-Object Xml.XmlNamespaceManager($doc.NameTable); $ns.AddNamespace('w', $W)
function NS($d) { $n = New-Object Xml.XmlNamespaceManager($d.NameTable); $n.AddNamespace('w', $W); return ,$n }
$nsH = NS $hdr; $nsF = NS $ftr; $nsS = NS $sty
function A($node, [string]$attr) { if ($null -eq $node) { return $null }; $v = $node.GetAttribute($attr, $W); if ($v -eq '') { return $null }; return $v }
function Enc([string]$s) { return [System.Net.WebUtility]::HtmlEncode($s) }

# defaults from the Normal style
$normal = $sty.SelectSingleNode("//w:style[@w:styleId='Normal']", $nsS)
$defSz = 10.0; $defAfter = 0; $defLine = 1.15
if ($normal) {
  $sz = $normal.SelectSingleNode('w:rPr/w:sz', $nsS); if ($sz) { $defSz = [double](A $sz 'val') / 2 }
  $sp = $normal.SelectSingleNode('w:pPr/w:spacing', $nsS); if ($sp) { $a = A $sp 'after'; if ($a) { $defAfter = [double]$a / 20 }; $l = A $sp 'line'; if ($l -and (A $sp 'lineRule') -ne 'exact') { $defLine = [double]$l / 240 } }
}

function RunHtml($r, $nsm) {
  $rpr = $r.SelectSingleNode('w:rPr', $nsm); $css = @()
  if ($rpr) {
    $f = $rpr.SelectSingleNode('w:rFonts', $nsm); $fa = A $f 'ascii'; if ($fa) { $css += "font-family:'$fa',Arial,sans-serif" }
    $b = $rpr.SelectSingleNode('w:b', $nsm); if ($b -and (A $b 'val') -notin @('0', 'false')) { $css += 'font-weight:bold' }
    $i = $rpr.SelectSingleNode('w:i', $nsm); if ($i -and (A $i 'val') -notin @('0', 'false')) { $css += 'font-style:italic' }
    $u = $rpr.SelectSingleNode('w:u', $nsm); if ($u -and (A $u 'val') -ne 'none') { $css += 'text-decoration:underline' }
    $sz = $rpr.SelectSingleNode('w:sz', $nsm); if ($sz) { $css += "font-size:$([double](A $sz 'val') / 2)pt" }
    $c = $rpr.SelectSingleNode('w:color', $nsm); $cv = A $c 'val'; if ($cv -and $cv -ne 'auto') { $css += "color:#$cv" }
    $sh = $rpr.SelectSingleNode('w:shd', $nsm); $sf = A $sh 'fill'; if ($sf -and $sf -ne 'auto') { $css += "background:#$sf" }
  }
  $txt = ''
  foreach ($ch in $r.ChildNodes) {
    switch ($ch.LocalName) { 't' { $txt += (Enc $ch.InnerText) } 'tab' { $txt += '&emsp;' } 'br' { if ((A $ch 'type') -ne 'page') { $txt += '<br>' } } }
  }
  if ($txt -eq '') { return '' }
  return "<span style=`"$($css -join ';')`">$txt</span>"
}
function ParaHtml($p, $nsm, [bool]$inCell = $false) {
  $ppr = $p.SelectSingleNode('w:pPr', $nsm); $css = @(); $after = $defAfter; $before = 0
  if ($inCell) { $after = 0 }
  if ($ppr) {
    $jc = $ppr.SelectSingleNode('w:jc', $nsm); $j = A $jc 'val'; if ($j) { $map = @{ 'center' = 'center'; 'right' = 'right'; 'end' = 'right'; 'both' = 'justify'; 'left' = 'left'; 'start' = 'left' }; if ($map.ContainsKey($j)) { $css += "text-align:$($map[$j])" } }
    $sp = $ppr.SelectSingleNode('w:spacing', $nsm); if ($sp) { $a = A $sp 'after'; if ($a) { $after = [double]$a / 20 }; $bf = A $sp 'before'; if ($bf) { $before = [double]$bf / 20 }; if ((A $sp 'lineRule') -eq 'exact' -and (A $sp 'line') -and [double](A $sp 'line') -le 200) { $css += "line-height:$([double](A $sp 'line') / 20)pt;height:$([double](A $sp 'line') / 20)pt;overflow:hidden" } }
    $sh = $ppr.SelectSingleNode('w:shd', $nsm); $sf = A $sh 'fill'; if ($sf -and $sf -ne 'auto') { $css += "background:#$sf;padding:2pt 4pt" }
    $ind = $ppr.SelectSingleNode('w:ind', $nsm); $il = A $ind 'left'; if ($il) { $css += "margin-left:$([double]$il / 20)pt" }
    if ($ppr.SelectSingleNode('w:pageBreakBefore', $nsm)) { $css += 'break-before:page;page-break-before:always' }
  }
  $css += "margin-top:$($before)pt;margin-bottom:$($after)pt"
  $inner = ''; foreach ($r in $p.SelectNodes('w:r|w:hyperlink/w:r', $nsm)) { $inner += (RunHtml $r $nsm) }
  if ($inner -eq '') { $inner = '&nbsp;' }
  $pb = ''; if ($p.SelectNodes('.//w:br[@w:type="page"]', $nsm).Count -gt 0) { $pb = '<div class="pb"></div>' }
  return "<p style=`"$($css -join ';')`">$inner</p>$pb"
}
function TableHtml($tbl, $nsm) {
  $rows = @($tbl.SelectNodes('w:tr', $nsm))
  $grid = @($tbl.SelectNodes('w:tblGrid/w:gridCol', $nsm) | ForEach-Object { [double](A $_ 'w') })
  $total = ($grid | Measure-Object -Sum).Sum
  # map vertical merges: rowspan for each restart cell
  $layout = @()
  foreach ($tr in $rows) {
    $col = 0; $cells = @()
    foreach ($tc in $tr.SelectNodes('w:tc', $nsm)) {
      $gs = $tc.SelectSingleNode('w:tcPr/w:gridSpan', $nsm); $span = 1; if ($gs) { $span = [int](A $gs 'val') }
      $vm = $tc.SelectSingleNode('w:tcPr/w:vMerge', $nsm); $vmode = 'none'; if ($vm) { if ((A $vm 'val') -eq 'restart') { $vmode = 'restart' } else { $vmode = 'cont' } }
      $cells += [pscustomobject]@{ tc = $tc; col = $col; span = $span; v = $vmode; rowspan = 1 }
      $col += $span
    }
    $layout += , $cells
  }
  for ($ri = 0; $ri -lt $layout.Count; $ri++) {
    foreach ($c in $layout[$ri]) {
      if ($c.v -eq 'restart') { $n = 1; for ($k = $ri + 1; $k -lt $layout.Count; $k++) { $m = $layout[$k] | Where-Object { $_.col -eq $c.col -and $_.v -eq 'cont' }; if ($m) { $n++ } else { break } }; $c.rowspan = $n }
    }
  }
  $h = '<table><colgroup>' + (($grid | ForEach-Object { "<col style=`"width:$([math]::Round(100 * $_ / $total, 2))%`">" }) -join '') + '</colgroup>'
  $hasHead = $null -ne $rows[0].SelectSingleNode('w:trPr/w:tblHeader', $nsm)
  for ($ri = 0; $ri -lt $layout.Count; $ri++) {
    if ($hasHead -and $ri -eq 0) { $h += '<thead>' } elseif ($hasHead -and $ri -eq 1) { $h += '</thead><tbody>' }
    $h += '<tr>'
    foreach ($c in $layout[$ri]) {
      if ($c.v -eq 'cont') { continue }
      $tcPr = $c.tc.SelectSingleNode('w:tcPr', $nsm); $css = @()
      $sh = $null; if ($tcPr) { $sh = $tcPr.SelectSingleNode('w:shd', $nsm) }; $sf = A $sh 'fill'; if ($sf -and $sf -ne 'auto') { $css += "background:#$sf" }
      $va = $null; if ($tcPr) { $va = $tcPr.SelectSingleNode('w:vAlign', $nsm) }; $vv = A $va 'val'; if ($vv -eq 'center') { $css += 'vertical-align:middle' } elseif ($vv -eq 'bottom') { $css += 'vertical-align:bottom' }
      $inner = ''; foreach ($ch in $c.tc.ChildNodes) { if ($ch.LocalName -eq 'p') { $inner += (ParaHtml $ch $nsm $true) } elseif ($ch.LocalName -eq 'tbl') { $inner += (TableHtml $ch $nsm) } }
      $attr = ''; if ($c.span -gt 1) { $attr += " colspan=`"$($c.span)`"" }; if ($c.rowspan -gt 1) { $attr += " rowspan=`"$($c.rowspan)`"" }
      $h += "<td$attr style=`"$($css -join ';')`">$inner</td>"
    }
    $h += '</tr>'
  }
  if ($hasHead) { $h += $(if ($layout.Count -gt 1) { '</tbody>' } else { '</thead>' }) }
  return $h + '</table>'
}

# header: logo + company text box
$hdrLines = ''; $tb = $hdr.SelectNodes('//w:txbxContent', $nsH)
if ($tb.Count) { foreach ($p in $tb[0].SelectNodes('w:p', $nsH)) { $hdrLines += (ParaHtml $p $nsH $true) } }
$logoHtml = $(if ($logo) { "<img src=`"$logo`">" } else { '' })
$ftrText = ''; foreach ($p in $ftr.SelectNodes('//w:p', $nsF)) { foreach ($t in $p.SelectNodes('.//w:t', $nsF)) { $ftrText += $t.InnerText }; break }
$ftrText = ($ftrText -replace '\s*Page\s*\d*\s*of\s*\d*\s*$', '').Trim()

# group body elements like Word's "keep with next": a paragraph with keepNext (or a table whose rows all keep
# with next) joins the following element; each group is one block that avoids a page break inside it
# a table with a repeating header row (tblHeader) may break between rows: its lead-in stays with it, the table flows
$bodyHtml = ''; $grp = ''; $join = $false
foreach ($c in $doc.SelectSingleNode('//w:body', $ns).ChildNodes) {
  $flow = $false
  if ($c.LocalName -eq 'p') { $h = ParaHtml $c $ns $false; $kn = $null -ne $c.SelectSingleNode('w:pPr/w:keepNext', $ns) }
  elseif ($c.LocalName -eq 'tbl') { $h = TableHtml $c $ns; $lastPs = @($c.SelectNodes('w:tr[last()]/w:tc/w:p', $ns)); $kn = ($lastPs.Count -gt 0) -and (@($lastPs | Where-Object { -not $_.SelectSingleNode('w:pPr/w:keepNext', $ns) }).Count -eq 0); $flow = $null -ne $c.SelectSingleNode('w:tr[1]/w:trPr/w:tblHeader', $ns) }
  else { continue }
  if (-not $join -and $grp -ne '') { $bodyHtml += "<div class=`"keep`">$grp</div>"; $grp = '' }
  if ($flow) { $bodyHtml += "<div class=`"flow`"><div class=`"lead`">$grp</div>$h</div>"; $grp = ''; $join = $false; continue }
  $grp += $h; $join = $kn
}
if ($grp -ne '') { $bodyHtml += "<div class=`"keep`">$grp</div>" }

$css = @"
@page { size: 8.5in 11in; margin: 0.4in 0.75in 0.35in 0.75in; }
body { font-family: Arial, sans-serif; font-size: $($defSz)pt; line-height: $defLine; color: #000; margin: 0; }
p { margin: 0; }
table { border-collapse: collapse; width: 100%; table-layout: fixed; }
td { border: 0.75pt solid #000; padding: 2pt 4pt; vertical-align: top; overflow-wrap: break-word; }
table:not(.page) tr { page-break-inside: avoid; }
.pb { page-break-after: always; }
.keep { break-inside: avoid; page-break-inside: avoid; }
.flow .lead { break-inside: avoid; break-after: avoid; page-break-after: avoid; }
thead { display: table-header-group; }
.page { width: 100%; border: none; table-layout: auto; } .page > thead > tr > td, .page > tfoot > tr > td, .page > tbody > tr > td { border: none; padding: 0; } .hdr { display: flex; align-items: center; gap: 14pt; height: 0.75in; margin-bottom: 0.15in; }
.hdr img { width: 1.13in; height: 0.56in; object-fit: contain; }
.hdr .txt p { line-height: 1.1; }
.ftr { text-align: center; font-size: 7pt; color: #555; padding-top: 6pt; border-top: 0.5pt solid #ccc; margin-top: 6pt; }
"@
$html = "<!doctype html><html><head><meta charset=`"utf-8`"><title>Quotation</title><style>$css</style></head><body><table class=`"page`"><thead><tr><td><div class=`"hdr`">$logoHtml<div class=`"txt`">$hdrLines</div></div></td></tr></thead><tfoot><tr><td><div class=`"ftr`">$(Enc $ftrText)</div></td></tr></tfoot><tbody><tr><td>$bodyHtml</td></tr></tbody></table></body></html>"
$htmlPath = Join-Path ([IO.Path]::GetTempPath()) ("quote-render-" + [guid]::NewGuid().ToString('N') + ".html")
[IO.File]::WriteAllText($htmlPath, $html, (New-Object Text.UTF8Encoding($false)))

$prof = Join-Path ([IO.Path]::GetTempPath()) 'quote-edge-profile'
$edge = 'C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe'
$uri = ([Uri]$htmlPath).AbsoluteUri
$p = Start-Process -FilePath $edge -ArgumentList @('--headless=new', '--disable-gpu', '--no-first-run', "--user-data-dir=`"$prof`"", '--no-pdf-header-footer', "--print-to-pdf=`"$Pdf`"", "`"$uri`"") -PassThru -Wait -WindowStyle Hidden
if ($Keep) { "html: $htmlPath" } else { Remove-Item -LiteralPath $htmlPath -ErrorAction SilentlyContinue }
"pdf: $Pdf (edge exit $($p.ExitCode))"
