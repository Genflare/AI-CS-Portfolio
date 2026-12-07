# For correcting our own quotation PDFs when the source .docx is gone (e.g. a wrong unit price).
# Patches text in an existing PDF (no source docx): renders each page with pdf.js in headless Edge, covers the old text with the
# sampled cell background, draws the new text, then prints to a new PDF (pages become images).
# Edits JSON: [{ "page":1, "x":429.5, "y":492.1, "w":35.6, "h":9.9, "text":"RM 0.20", "font":"Times New Roman", "bold":false, "bg":"#ffffff" (optional) }]
# x, y, w, h = values of the old text item in PDF points (y is the baseline measured from the page bottom; see the text dump).
param([string]$InPdf, [string]$OutPdf, [string]$EditsJson, [double]$Scale = 3.0, [switch]$Keep)
$edge = 'C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe'
$work = Join-Path ([IO.Path]::GetTempPath()) ('pt-' + [guid]::NewGuid().ToString('N')); New-Item -ItemType Directory -Force $work | Out-Null
$prof = Join-Path ([IO.Path]::GetTempPath()) 'quote-edge-profile'
$b64 = [Convert]::ToBase64String([IO.File]::ReadAllBytes($InPdf))
$edits = [IO.File]::ReadAllText($EditsJson, [Text.Encoding]::UTF8)

$render = @"
<!doctype html><html><head><meta charset="utf-8">
<script src="https://cdnjs.cloudflare.com/ajax/libs/pdf.js/3.11.174/pdf.min.js"></script><script src="https://cdnjs.cloudflare.com/ajax/libs/pdf.js/3.11.174/pdf.worker.min.js"></script>
</head><body><div id="out"></div><script>
pdfjsLib.GlobalWorkerOptions.workerSrc = 'https://cdnjs.cloudflare.com/ajax/libs/pdf.js/3.11.174/pdf.worker.min.js';
const raw = atob('$b64'); const bytes = new Uint8Array(raw.length); for (let i = 0; i < raw.length; i++) bytes[i] = raw.charCodeAt(i);
const EDITS = $edits, SCALE = $Scale;
(async () => {
  const pdf = await pdfjsLib.getDocument({ data: bytes }).promise; let html = '';
  for (let n = 1; n <= pdf.numPages; n++) {
    const page = await pdf.getPage(n); const vp = page.getViewport({ scale: SCALE }); const base = page.getViewport({ scale: 1 });
    const c = document.createElement('canvas'); c.width = vp.width; c.height = vp.height; const ctx = c.getContext('2d', { willReadFrequently: true });
    ctx.fillStyle = '#fff'; ctx.fillRect(0, 0, c.width, c.height);
    await page.render({ canvasContext: ctx, viewport: vp }).promise;
    for (const e of EDITS.filter(e => e.page === n)) {
      const cx = e.x * SCALE, cy = (base.height - e.y) * SCALE, hh = e.h * SCALE, ww = e.w * SCALE;
      let bg = e.bg;
      if (!bg) { const d = ctx.getImageData(Math.max(0, Math.round(cx - 6 * SCALE)), Math.round(cy - hh * 0.35), 1, 1).data; bg = 'rgb(' + d[0] + ',' + d[1] + ',' + d[2] + ')'; }
      ctx.fillStyle = bg; ctx.fillRect(cx - 2 * SCALE, cy - hh * 0.92, ww + 4 * SCALE, hh * 1.25);
      // text colour from background brightness
      const tmp = document.createElement('canvas').getContext('2d'); tmp.fillStyle = bg; tmp.fillRect(0, 0, 1, 1); const p = tmp.getImageData(0, 0, 1, 1).data;
      const lum = 0.299 * p[0] + 0.587 * p[1] + 0.114 * p[2];
      ctx.fillStyle = e.color || (lum < 110 ? '#ffffff' : '#000000'); ctx.textBaseline = 'alphabetic'; ctx.textAlign = 'left';
      ctx.font = (e.italic ? 'italic ' : '') + (e.bold ? 'bold ' : '') + (e.h * SCALE * (e.fs || 1)) + 'px ' + (e.font || 'Times New Roman');
      ctx.fillText(e.text, cx, cy);
    }
    html += '<div class="pg" style="width:' + base.width + 'pt;height:' + base.height + 'pt"><img src="' + c.toDataURL('image/jpeg', 0.95) + '"></div>';
    if (n === 1) document.title = base.width + 'x' + base.height;
  }
  document.getElementById('out').innerHTML = html; document.body.setAttribute('data-done', '1');
  document.querySelectorAll('script').forEach(s => s.remove());
})().catch(e => { document.body.innerHTML = 'ERROR ' + e; });
</script></body></html>
"@
$renderPath = Join-Path $work 'render.html'; [IO.File]::WriteAllText($renderPath, $render, (New-Object Text.UTF8Encoding($false)))
$dumpPath = Join-Path $work 'static.html'
Start-Process -FilePath $edge -ArgumentList @('--headless=new', '--disable-gpu', '--no-first-run', "--user-data-dir=`"$prof`"", '--virtual-time-budget=60000', '--dump-dom', "`"$(([Uri]$renderPath).AbsoluteUri)`"") -Wait -WindowStyle Hidden -RedirectStandardOutput $dumpPath
$dom = [IO.File]::ReadAllText($dumpPath)
if ($dom -notmatch 'data-done="1"') { throw ("render failed: " + $dom.Substring(0, [Math]::Min(300, $dom.Length))) }
$size = [regex]::Match($dom, '<title>([\d\.]+)x([\d\.]+)</title>'); $pw = $size.Groups[1].Value; $ph = $size.Groups[2].Value
$css = "<style>@page{size:${pw}pt ${ph}pt;margin:0}html,body{margin:0;padding:0}.pg{page-break-after:always;overflow:hidden}.pg:last-child{page-break-after:auto}.pg img{width:100%;height:100%;display:block}</style>"
$dom = $dom -replace '</head>', ($css + '</head>')
[IO.File]::WriteAllText($dumpPath, $dom, (New-Object Text.UTF8Encoding($false)))
$p2 = Start-Process -FilePath $edge -ArgumentList @('--headless=new', '--disable-gpu', '--no-first-run', "--user-data-dir=`"$prof`"", '--no-pdf-header-footer', "--print-to-pdf=`"$OutPdf`"", "`"$(([Uri]$dumpPath).AbsoluteUri)`"") -PassThru -Wait -WindowStyle Hidden
"out: $OutPdf (page ${pw}x${ph}pt, edge exit $($p2.ExitCode))"
if ($Keep) { "work: $work" } else { Remove-Item -LiteralPath $work -Recurse -Force -ErrorAction SilentlyContinue }
