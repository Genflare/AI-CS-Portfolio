# Pulls text out of a PDF, page by page, for the weekly report. Lines are grouped by height and
# wide gaps become " | ", which keeps simple tables readable.
# Usage: powershell -NoProfile -File pdftext.ps1 -Path report.pdf -OutFile report.txt
# Limits: a small hand-written parser, not a full PDF reader. It handles Flate streams, ToUnicode
# maps, fonts named F1, F2... and text drawn as <hex> Tj, which is what the PDFs it was written for
# use. It does not handle TJ arrays, (literal) strings, object streams or encrypted files.
param([string]$Path,[string]$OutFile)
$lat=[Text.Encoding]::GetEncoding(28591)
$s=$lat.GetString([IO.File]::ReadAllBytes($Path))
function Inflate($bytes){
  try{ $ms=New-Object IO.MemoryStream(,$bytes); $null=$ms.ReadByte(); $null=$ms.ReadByte()
    $ds=New-Object IO.Compression.DeflateStream($ms,[IO.Compression.CompressionMode]::Decompress)
    $o=New-Object IO.MemoryStream; $ds.CopyTo($o); return $o.ToArray() }catch{ return $null } }
$objs=@{}
foreach($m in [regex]::Matches($s,'(?s)(\d+) 0 obj(.*?)endobj')){
  $id=[int]$m.Groups[1].Value; $body=$m.Groups[2].Value; $dict=$body; $data=$null
  $si=$body.IndexOf('stream')
  if($si -ge 0){ $dict=$body.Substring(0,$si); $st=$si+6; if($body[$st] -eq "`r"){$st++}; if($body[$st] -eq "`n"){$st++}
    $en=$body.LastIndexOf('endstream'); if($en -lt $st){$en=$body.Length}
    $raw=$lat.GetBytes($body.Substring($st,$en-$st))
    if($dict -match 'FlateDecode'){ $data=Inflate $raw } else { $data=$raw } }
  $objs[$id]=@{dict=$dict;data=$data}
}
$cmaps=@{}
foreach($id in $objs.Keys){ $o=$objs[$id]
  if($o.data -and $o.dict -notmatch '/Subtype'){ $t=$lat.GetString($o.data)
    if($t -match 'beginbfchar|beginbfrange'){ $map=@{}
      foreach($blk in [regex]::Matches($t,'(?s)beginbfchar(.*?)endbfchar')){ foreach($m in [regex]::Matches($blk.Groups[1].Value,'<([0-9A-Fa-f]+)>\s*<([0-9A-Fa-f]+)>')){ $map[[Convert]::ToInt32($m.Groups[1].Value,16)]=$m.Groups[2].Value } }
      foreach($blk in [regex]::Matches($t,'(?s)beginbfrange(.*?)endbfrange')){ foreach($m in [regex]::Matches($blk.Groups[1].Value,'<([0-9A-Fa-f]+)>\s*<([0-9A-Fa-f]+)>\s*<([0-9A-Fa-f]+)>')){ $lo=[Convert]::ToInt32($m.Groups[1].Value,16);$hi=[Convert]::ToInt32($m.Groups[2].Value,16);$st2=[Convert]::ToInt32($m.Groups[3].Value,16); for($c=$lo;$c -le $hi;$c++){ $map[$c]=('{0:X4}' -f ($st2+$c-$lo)) } } }
      $cmaps[$id]=$map } } }
$fontMap=@{}
foreach($id in $objs.Keys){ $d=$objs[$id].dict; if($d -match '/Type\s*/Font\s' -and $d -match '/ToUnicode\s+(\d+) 0 R'){ $fontMap[$id]=[int]$Matches[1] } }
function Dec($hex,$map){ $sb=New-Object Text.StringBuilder
  for($i=0;$i -lt $hex.Length;$i+=2){ $k=[Convert]::ToInt32($hex.Substring($i,2),16)
    if($map -and $map.ContainsKey($k)){ $u=$map[$k]; for($j=0;$j -lt $u.Length;$j+=4){ [void]$sb.Append([char][Convert]::ToInt32($u.Substring($j,4),16)) } } else { [void]$sb.Append('?') } }
  $sb.ToString() }
$lines=New-Object Collections.Generic.List[string]; $pageNo=0
$pageIds=@(); foreach($m in [regex]::Matches($s,'(?s)(\d+) 0 obj(.*?)endobj')){ if($m.Groups[2].Value -match '/Type\s*/Page[^s]'){ $pageIds+=[int]$m.Groups[1].Value } }
foreach($pg in $pageIds){
  $pageNo++; $lines.Add("===== PAGE $pageNo =====")
  $pd=$objs[$pg].dict; $fonts=@{}
  foreach($m in [regex]::Matches($pd,'/(F\d+)\s+(\d+) 0 R')){ $fonts[$m.Groups[1].Value]=[int]$m.Groups[2].Value }
  $conts=@(); if($pd -match '/Contents\s*\[(.*?)\]'){ $conts=[regex]::Matches($Matches[1],'(\d+) 0 R')|%{[int]$_.Groups[1].Value} } elseif($pd -match '/Contents\s+(\d+) 0 R'){ $conts=@([int]$Matches[1]) }
  $runs=New-Object Collections.Generic.List[object]
  foreach($c in $conts){ $d=$objs[$c].data; if(-not $d){continue}; $t=$lat.GetString($d)
    $curMap=$null; $x=0.0;$y=0.0; $actual=$null
    foreach($tok in [regex]::Matches($t,'ActualText\s*<FEFF([0-9A-Fa-f]*)>|/(F\d+)\s+[\d.]+\s+Tf|([-\d.]+)\s+([-\d.]+)\s+([-\d.]+)\s+([-\d.]+)\s+([-\d.]+)\s+([-\d.]+)\s+Tm|([-\d.]+)\s+([-\d.]+)\s+Td|<([0-9A-Fa-f]+)>\s*Tj')){
      if($tok.Groups[1].Success){ $h=$tok.Groups[1].Value; $sb=''; for($j=0;$j+3 -lt $h.Length+0;$j+=4){ $sb+=[char][Convert]::ToInt32($h.Substring($j,4),16) }; $actual=$sb }
      elseif($tok.Groups[2].Success){ $fid=$fonts[$tok.Groups[2].Value]; $curMap=$null; if($fid -and $fontMap.ContainsKey($fid)){ $curMap=$cmaps[$fontMap[$fid]] } }
      elseif($tok.Groups[3].Success){ $x=[double]$tok.Groups[7].Value; $y=[double]$tok.Groups[8].Value }
      elseif($tok.Groups[9].Success){ $x+=[double]$tok.Groups[9].Value; $y+=[double]$tok.Groups[10].Value }
      elseif($tok.Groups[11].Success){ if($actual -ne $null){ $txt=$actual; $actual=$null } else { $txt=Dec $tok.Groups[11].Value $curMap }; $runs.Add([pscustomobject]@{x=$x;y=$y;t=$txt}) }
    }
  }
  foreach($g in ($runs | Group-Object { [Math]::Round($_.y/4) } | Sort-Object { [double]$_.Name })){
    $sb=''; $prev=$null
    foreach($r in ($g.Group | Sort-Object x)){ if($prev -ne $null -and ($r.x-$prev) -gt 45){ $sb+=' | ' }; $sb+=$r.t; $prev=$r.x }
    $lines.Add($sb) }
}
Set-Content -Encoding UTF8 -Path $OutFile -Value $lines
"done: $($lines.Count) lines, pages $pageNo"
