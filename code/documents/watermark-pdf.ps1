# Watermarks a PDF for one customer: renders each page with pdf.js in headless Edge, draws a diagonal
# watermark on top, then prints the result to a new PDF (pages become images, so the mark is much harder to remove).
param([string]$InPdf, [string]$OutPdf, [string]$Line1, [string]$Line2 = 'For reference only', [double]$Scale = 2.5, [switch]$Keep)
$edge = 'C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe'
$work = Join-Path ([IO.Path]::GetTempPath()) ('wm-' + [guid]::NewGuid().ToString('N')); New-Item -ItemType Directory -Force $work | Out-Null
$prof = Join-Path ([IO.Path]::GetTempPath()) 'quote-edge-profile'
$b64 = [Convert]::ToBase64String([IO.File]::ReadAllBytes($InPdf))
$l1 = ($Line1 | ConvertTo-Json); $l2 = ($Line2 | ConvertTo-Json)

$render = @"
<!doctype html><html><head><meta charset="utf-8">
<script src="https://cdnjs.cloudflare.com/ajax/libs/pdf.js/3.11.174/pdf.min.js"></script><script src="https://cdnjs.cloudflare.com/ajax/libs/pdf.js/3.11.174/pdf.worker.min.js"></script>
</head><body><div id="out"></div><script>
pdfjsLib.GlobalWorkerOptions.workerSrc = 'https://cdnjs.cloudflare.com/ajax/libs/pdf.js/3.11.174/pdf.worker.min.js';
const raw = atob('$b64'); const bytes = new Uint8Array(raw.length); for (let i = 0; i < raw.length; i++) bytes[i] = raw.charCodeAt(i);
const L1 = $l1, L2 = $l2, SCALE = $Scale;
(async () => {
  document.body.setAttribute('data-step','start'); const pdf = await pdfjsLib.getDocument({ data: bytes }).promise; document.body.setAttribute('data-step','loaded ' + pdf.numPages);
  let html = '';
  for (let n = 1; n <= pdf.numPages; n++) {
    const page = await pdf.getPage(n); const vp = page.getViewport({ scale: SCALE }); const base = page.getViewport({ scale: 1 });
    const c = document.createElement('canvas'); c.width = vp.width; c.height = vp.height; const ctx = c.getContext('2d');
    ctx.fillStyle = '#fff'; ctx.fillRect(0, 0, c.width, c.height);
    await page.render({ canvasContext: ctx, viewport: vp }).promise; document.body.setAttribute('data-step','rendered ' + n);
    // watermark: large diagonal centre text + smaller tiled repeats
    const W = c.width, H = c.height, ang = -Math.atan2(H, W);
    ctx.save(); ctx.translate(W / 2, H / 2); ctx.rotate(ang); ctx.textAlign = 'center'; ctx.textBaseline = 'middle';
    let fs = Math.min(W, H) * 0.075; ctx.font = 'bold ' + fs + 'px Arial';
    while (ctx.measureText(L1).width > Math.hypot(W, H) * 0.8 && fs > 10) { fs -= 2; ctx.font = 'bold ' + fs + 'px Arial'; }
    ctx.fillStyle = 'rgba(200, 30, 30, 0.22)'; ctx.fillText(L1, 0, -fs * 0.6);
    ctx.font = 'bold ' + (fs * 0.55) + 'px Arial'; ctx.fillText(L2, 0, fs * 0.6);
    ctx.font = (fs * 0.32) + 'px Arial'; ctx.fillStyle = 'rgba(200, 30, 30, 0.16)';
    const step = fs * 1.4, span = Math.hypot(W, H); const tile = L1 + ' - ' + L2, tw = ctx.measureText(tile).width * 1.12;
    for (let y = -span / 2; y <= span / 2; y += step) for (let x = -span / 2 + ((Math.round(y / step) % 2) ? tw * 0.5 : 0); x <= span / 2; x += tw) {
      if (Math.abs(y) < fs * 1.6 && Math.abs(x) < span * 0.3) continue;
      ctx.fillText(tile, x, y);
    }
    ctx.restore();
    html += '<div class="pg" style="width:' + base.width + 'pt;height:' + base.height + 'pt"><img src="' + c.toDataURL('image/jpeg', 0.92) + '"></div>';
    if (n === 1) document.title = base.width + 'x' + base.height;
  }
  document.getElementById('out').innerHTML = html; document.body.setAttribute('data-done', '1');
  document.querySelectorAll('script').forEach(s => s.remove());
})().catch(e => { document.body.innerHTML = 'ERROR ' + e; });
</script></body></html>
"@
$renderPath = Join-Path $work 'render.html'; [IO.File]::WriteAllText($renderPath, $render, (New-Object Text.UTF8Encoding($false)))
$dumpPath = Join-Path $work 'static.html'
$p = Start-Process -FilePath $edge -ArgumentList @('--headless=new', '--disable-gpu', '--no-first-run', "--user-data-dir=`"$prof`"", '--virtual-time-budget=60000', '--dump-dom', "`"$(([Uri]$renderPath).AbsoluteUri)`"") -PassThru -Wait -WindowStyle Hidden -RedirectStandardOutput $dumpPath
$dom = [IO.File]::ReadAllText($dumpPath)
if ($dom -notmatch 'data-done="1"') { throw ("render failed: " + $dom.Substring(0, [Math]::Min(300, $dom.Length))) }
$size = [regex]::Match($dom, '<title>([\d\.]+)x([\d\.]+)</title>')
$pw = $size.Groups[1].Value; $ph = $size.Groups[2].Value
$css = "<style>@page{size:${pw}pt ${ph}pt;margin:0}html,body{margin:0;padding:0}.pg{page-break-after:always;overflow:hidden}.pg:last-child{page-break-after:auto}.pg img{width:100%;height:100%;display:block}</style>"
$dom = $dom -replace '</head>', ($css + '</head>')
[IO.File]::WriteAllText($dumpPath, $dom, (New-Object Text.UTF8Encoding($false)))
$p2 = Start-Process -FilePath $edge -ArgumentList @('--headless=new', '--disable-gpu', '--no-first-run', "--user-data-dir=`"$prof`"", '--no-pdf-header-footer', "--print-to-pdf=`"$OutPdf`"", "`"$(([Uri]$dumpPath).AbsoluteUri)`"") -PassThru -Wait -WindowStyle Hidden
"out: $OutPdf (page ${pw}x${ph}pt, edge exit $($p2.ExitCode))"
if ($Keep) { "work: $work" } else { Remove-Item -LiteralPath $work -Recurse -Force -ErrorAction SilentlyContinue }
