# Renders every page of a PDF side by side into one PNG (pdf.js in headless Edge), to check page breaks and gaps.
param([string]$InPdf, [string]$OutPng, [int]$PerRow = 4, [double]$Scale = 0.6, [switch]$Keep)
$edge = 'C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe'
$work = Join-Path ([IO.Path]::GetTempPath()) ('pv-' + [guid]::NewGuid().ToString('N')); New-Item -ItemType Directory -Force $work | Out-Null
$prof = Join-Path ([IO.Path]::GetTempPath()) 'quote-edge-profile'
$b64 = [Convert]::ToBase64String([IO.File]::ReadAllBytes($InPdf))
$render = @"
<!doctype html><html><head><meta charset="utf-8">
<script src="https://cdnjs.cloudflare.com/ajax/libs/pdf.js/3.11.174/pdf.min.js"></script><script src="https://cdnjs.cloudflare.com/ajax/libs/pdf.js/3.11.174/pdf.worker.min.js"></script>
<style>body{margin:0;background:#888}#out{display:grid;grid-template-columns:repeat($PerRow,max-content);gap:8px;padding:8px}canvas{background:#fff;display:block}</style>
</head><body><div id="out"></div><script>
pdfjsLib.GlobalWorkerOptions.workerSrc = 'https://cdnjs.cloudflare.com/ajax/libs/pdf.js/3.11.174/pdf.worker.min.js';
const raw = atob('$b64'); const bytes = new Uint8Array(raw.length); for (let i = 0; i < raw.length; i++) bytes[i] = raw.charCodeAt(i);
(async () => {
  const pdf = await pdfjsLib.getDocument({ data: bytes }).promise;
  for (let n = 1; n <= pdf.numPages; n++) {
    const page = await pdf.getPage(n); const vp = page.getViewport({ scale: $Scale });
    const c = document.createElement('canvas'); c.width = vp.width; c.height = vp.height; document.getElementById('out').appendChild(c);
    await page.render({ canvasContext: c.getContext('2d'), viewport: vp }).promise;
  }
  const r = document.getElementById('out').getBoundingClientRect(); document.title = Math.ceil(r.width) + 'x' + Math.ceil(r.height) + 'x' + pdf.numPages;
})();
</script></body></html>
"@
$rp = Join-Path $work 'pv.html'; [IO.File]::WriteAllText($rp, $render, (New-Object Text.UTF8Encoding($false)))
$p = Start-Process -FilePath $edge -ArgumentList @('--headless=new','--disable-gpu','--no-first-run',"--user-data-dir=`"$prof`"",'--virtual-time-budget=30000','--dump-dom',"`"$(([Uri]$rp).AbsoluteUri)`"") -PassThru -Wait -WindowStyle Hidden -RedirectStandardOutput (Join-Path $work 'dom.html')
$t = [regex]::Match([IO.File]::ReadAllText((Join-Path $work 'dom.html')), '<title>(\d+)x(\d+)x(\d+)</title>')
if (-not $t.Success) { throw "render failed: pdf.js did not finish (no internet for the CDN, or a damaged PDF). Work folder: $work" }
$w = [int]$t.Groups[1].Value + 16; $h = [int]$t.Groups[2].Value + 16
$p = Start-Process -FilePath $edge -ArgumentList @('--headless=new','--disable-gpu','--no-first-run',"--user-data-dir=`"$prof`"",'--virtual-time-budget=30000',"--window-size=$w,$h","--screenshot=`"$OutPng`"","`"$(([Uri]$rp).AbsoluteUri)`"") -PassThru -Wait -WindowStyle Hidden
"pages: $($t.Groups[3].Value), png ${w}x${h}: $OutPng"
if (-not $Keep) { Remove-Item -LiteralPath $work -Recurse -Force -ErrorAction SilentlyContinue }
