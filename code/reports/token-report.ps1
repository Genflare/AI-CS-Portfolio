<#
  Daily token report (read-only on the transcripts).
  Reads only the usage numbers + timestamp + model + message id from
  %USERPROFILE%\.claude\projects\**\*.jsonl. Never copies message text.
  Incremental: remembers how far it read each file (cache\ folder), so a daily run takes seconds.

  Usage:
    powershell -File token-report.ps1 [-Date yyyy-MM-dd] [-PlanPct 6] [-PlanReset 2026-12-03T13:00:00Z] [-Weekly] [-WriteLog] [-Detail]
  -Weekly   adds the week-over-week line (Fridays; also auto-on when the date is a Friday)
  -WriteLog writes/replaces the day's line in token-log.md
  -Detail   prints per-session / per-model breakdown (for checking)
#>
param(
  [string]$Date,
  [string]$PlanPct,
  [string]$PlanReset,
  [switch]$Weekly,
  [switch]$WriteLog,
  [switch]$Detail,
  [string]$Root = (Join-Path $env:USERPROFILE '.claude\projects')
)
$ErrorActionPreference = 'Stop'
$here = $PSScriptRoot
$cacheDir = Join-Path $here 'cache'
New-Item -ItemType Directory -Force $cacheDir | Out-Null

Add-Type -TypeDefinition @'
using System;
using System.Collections.Generic;
using System.IO;
using System.Text;
using System.Globalization;

public static class UsageScan {
  public class Agg { public long In, Out, CR, CW5, CW1, Msgs; }
  public static Dictionary<string, Agg> Totals = new Dictionary<string, Agg>();
  public static Dictionary<string, long> Offsets = new Dictionary<string, long>();
  public static HashSet<long> Seen = new HashSet<long>();
  public static long NewMsgs = 0, FilesTouched = 0, BytesRead = 0;

  static byte[] Marker = Encoding.ASCII.GetBytes("\"usage\":{");

  static long Hash(string s) {
    unchecked {
      ulong h = 14695981039346656037UL;
      for (int i = 0; i < s.Length; i++) { h ^= s[i]; h *= 1099511628211UL; }
      return (long)h;
    }
  }

  static int IndexOf(byte[] b, int n, byte[] pat) {
    int first = pat[0];
    int pos = 0;
    while (pos <= n - pat.Length) {
      int i = Array.IndexOf(b, (byte)first, pos, n - pat.Length - pos + 1);
      if (i < 0) return -1;
      bool ok = true;
      for (int k = 1; k < pat.Length; k++) { if (b[i + k] != pat[k]) { ok = false; break; } }
      if (ok) return i;
      pos = i + 1;
    }
    return -1;
  }

  static long Num(string s, int from, string key) {
    int i = s.IndexOf(key, from, StringComparison.Ordinal);
    if (i < 0) return -1;
    i += key.Length;
    long v = 0;
    while (i < s.Length && s[i] >= '0' && s[i] <= '9') { v = v * 10 + (s[i] - '0'); i++; }
    return v;
  }

  static string Str(string s, int from, string key) {
    int i = s.IndexOf(key, from, StringComparison.Ordinal);
    if (i < 0) return null;
    i += key.Length;
    int j = s.IndexOf('"', i);
    if (j < 0) return null;
    return s.Substring(i, j - i);
  }

  static void Process(byte[] b, int n, string session) {
    if (IndexOf(b, n, Marker) < 0) return;
    string line = Encoding.UTF8.GetString(b, 0, n);
    if (line.IndexOf("\"type\":\"assistant\"", StringComparison.Ordinal) < 0) return;
    int u = line.LastIndexOf("\"usage\":{", StringComparison.Ordinal);
    if (u < 0) return;
    int m = line.IndexOf("\"message\":{", StringComparison.Ordinal);
    if (m < 0) return;
    string model = Str(line, m, "\"model\":\"");
    if (string.IsNullOrEmpty(model) || model.StartsWith("<")) return;
    string id = Str(line, m, "\"id\":\"msg_");
    string ts = Str(line, 0, "\"timestamp\":\"");
    if (ts == null) return;
    long inp = Num(line, u, "\"input_tokens\":");
    long outp = Num(line, u, "\"output_tokens\":");
    long cr = Num(line, u, "\"cache_read_input_tokens\":");
    long cc = Num(line, u, "\"cache_creation_input_tokens\":");
    long w5 = Num(line, u, "\"ephemeral_5m_input_tokens\":");
    long w1 = Num(line, u, "\"ephemeral_1h_input_tokens\":");
    if (inp < 0) inp = 0; if (outp < 0) outp = 0; if (cr < 0) cr = 0; if (cc < 0) cc = 0;
    if (w5 < 0 && w1 < 0) { w5 = cc; w1 = 0; }
    if (w5 < 0) w5 = 0; if (w1 < 0) w1 = 0;
    string key = (id != null) ? id : (ts + "|" + inp + "|" + outp + "|" + cr + "|" + cc);
    if (!Seen.Add(Hash(key))) return;
    DateTime dt;
    if (!DateTime.TryParse(ts, CultureInfo.InvariantCulture, DateTimeStyles.AdjustToUniversal | DateTimeStyles.AssumeUniversal, out dt)) return;
    string day = dt.AddHours(8).ToString("yyyy-MM-dd", CultureInfo.InvariantCulture);
    string k = day + "\t" + session + "\t" + model;
    Agg a;
    if (!Totals.TryGetValue(k, out a)) { a = new Agg(); Totals[k] = a; }
    a.In += inp; a.Out += outp; a.CR += cr; a.CW5 += w5; a.CW1 += w1; a.Msgs++;
    NewMsgs++;
  }

  static string SessionOf(string root, string path) {
    string rel = path.Substring(root.Length).TrimStart('\\');
    string[] parts = rel.Split('\\');
    if (parts.Length <= 2) return Path.GetFileNameWithoutExtension(parts[parts.Length - 1]);
    return parts[1];
  }

  // path = plain path (cache key, session name); openPath = the same file with the \\?\ prefix.
  static void ScanFile(string root, string path, string openPath) {
    long start = 0;
    Offsets.TryGetValue(path, out start);
    long len;
    using (FileStream fs = new FileStream(openPath, FileMode.Open, FileAccess.Read, FileShare.ReadWrite | FileShare.Delete, 1 << 20)) {
      len = fs.Length;
      if (start > len) start = 0;
      if (start == len) return;
      FilesTouched++;
      string session = SessionOf(root, path);
      fs.Seek(start, SeekOrigin.Begin);
      byte[] chunk = new byte[4 << 20];
      byte[] line = new byte[1 << 16];
      int ll = 0;
      long consumed = 0;
      int read;
      while ((read = fs.Read(chunk, 0, chunk.Length)) > 0) {
        BytesRead += read;
        int pos = 0;
        while (pos < read) {
          int nl = Array.IndexOf(chunk, (byte)10, pos, read - pos);
          int segEnd = (nl < 0) ? read : nl;
          int segLen = segEnd - pos;
          if (ll + segLen > line.Length) {
            int nsz = line.Length;
            while (nsz < ll + segLen) nsz *= 2;
            Array.Resize(ref line, nsz);
          }
          Buffer.BlockCopy(chunk, pos, line, ll, segLen);
          ll += segLen;
          if (nl < 0) { pos = read; break; }
          try { Process(line, ll, session); } catch (Exception) { }
          consumed = consumed + ll + 1;
          ll = 0;
          pos = nl + 1;
        }
        if (line.Length > (64 << 20) && ll == 0) line = new byte[1 << 16];
      }
      Offsets[path] = start + consumed;   // only up to the last complete line
    }
  }

  // Fixed 2026-12-07 (review): the old single EnumerateFiles(AllDirectories) call silently skipped every
  // folder whose path is 248+ characters. Main's subagent transcripts (the learning-refresh agents) sit
  // under such a path, so their usage was never counted. The walk below uses the \\?\ long-path prefix,
  // goes folder by folder, and counts what it could not read instead of hiding it.
  public static long DirsSkipped = 0, FilesSkipped = 0;
  const string LongPrefix = @"\\?\";
  static string Short(string p) { return p.StartsWith(LongPrefix, StringComparison.Ordinal) ? p.Substring(LongPrefix.Length) : p; }

  public static void Scan(string root) {
    root = Short(Path.GetFullPath(root)).TrimEnd('\\');
    Stack<string> todo = new Stack<string>();
    todo.Push(LongPrefix + root);
    while (todo.Count > 0) {
      string dir = todo.Pop();
      string[] files, subs;
      try { files = Directory.GetFiles(dir, "*.jsonl"); subs = Directory.GetDirectories(dir); }
      catch (IOException) { DirsSkipped++; continue; }
      catch (UnauthorizedAccessException) { DirsSkipped++; continue; }
      foreach (string s in subs) todo.Push(s);
      foreach (string f in files) {
        // Cache keys and session names use the plain path, so the existing cache stays valid.
        try { ScanFile(root, Short(f), f); }
        catch (IOException) { FilesSkipped++; }
        catch (UnauthorizedAccessException) { FilesSkipped++; }
      }
    }
  }

  public static void Load(string dir) {
    string f = Path.Combine(dir, "files.tsv");
    if (File.Exists(f)) foreach (string l in File.ReadAllLines(f)) { string[] p = l.Split('\t'); if (p.Length == 2) Offsets[p[0]] = long.Parse(p[1]); }
    f = Path.Combine(dir, "agg.tsv");
    if (File.Exists(f)) foreach (string l in File.ReadAllLines(f)) {
      string[] p = l.Split('\t');
      if (p.Length == 9) {
        Agg a = new Agg();
        a.In = long.Parse(p[3]); a.Out = long.Parse(p[4]); a.CR = long.Parse(p[5]);
        a.CW5 = long.Parse(p[6]); a.CW1 = long.Parse(p[7]); a.Msgs = long.Parse(p[8]);
        Totals[p[0] + "\t" + p[1] + "\t" + p[2]] = a;
      }
    }
    f = Path.Combine(dir, "ids.bin");
    if (File.Exists(f)) {
      byte[] all = File.ReadAllBytes(f);
      for (int i = 0; i + 8 <= all.Length; i += 8) Seen.Add(BitConverter.ToInt64(all, i));
    }
  }

  public static void Save(string dir) {
    StringBuilder sb = new StringBuilder();
    foreach (KeyValuePair<string, long> kv in Offsets) sb.Append(kv.Key).Append('\t').Append(kv.Value).Append('\n');
    File.WriteAllText(Path.Combine(dir, "files.tsv"), sb.ToString());
    sb = new StringBuilder();
    foreach (KeyValuePair<string, Agg> kv in Totals) {
      Agg a = kv.Value;
      sb.Append(kv.Key).Append('\t').Append(a.In).Append('\t').Append(a.Out).Append('\t').Append(a.CR).Append('\t')
        .Append(a.CW5).Append('\t').Append(a.CW1).Append('\t').Append(a.Msgs).Append('\n');
    }
    File.WriteAllText(Path.Combine(dir, "agg.tsv"), sb.ToString());
    using (FileStream fs = new FileStream(Path.Combine(dir, "ids.bin"), FileMode.Create, FileAccess.Write)) {
      foreach (long h in Seen) { byte[] x = BitConverter.GetBytes(h); fs.Write(x, 0, 8); }
    }
  }
}
'@

# ---------- scan (incremental) ----------
[UsageScan]::Load($cacheDir)
$sw = [Diagnostics.Stopwatch]::StartNew()
[UsageScan]::Scan($Root)
[UsageScan]::Save($cacheDir)
$scanInfo = "scan {0:N1}s, {1} files with new data, {2:N0} MB read, {3:N0} new messages" -f $sw.Elapsed.TotalSeconds, [UsageScan]::FilesTouched, ([UsageScan]::BytesRead / 1MB), [UsageScan]::NewMsgs
if ([UsageScan]::DirsSkipped -or [UsageScan]::FilesSkipped) { Write-Warning ("could not read {0} folder(s) and {1} file(s); usage there is not counted" -f [UsageScan]::DirsSkipped, [UsageScan]::FilesSkipped) }

# ---------- prices: USD per million tokens (Anthropic list price, claude-api skill, cached 2026-11-03) ----------
# in, out, cache read, cache write 5m (1.25x in), cache write 1h (2x in). Haiku read 0.1x assumed.
$price = @{
  'claude-fable-5-2'  = @(8.00, 40.00, 0.20, 10.00, 16.00)
  'claude-opus-5-5'   = @(4.00, 20.00, 0.20,  5.00,  8.00)
  'claude-sonnet-5-5' = @(2.00, 10.00, 0.10,  2.50,  4.00)
  'claude-haiku-5-5'  = @(0.10,  0.50, 0.01,  0.125, 0.20)
}
$unknownModels = @{}

# ---------- session titles ----------
$map = @{}
$mapFile = Join-Path $here 'sessions.json'
if (Test-Path $mapFile) { (Get-Content $mapFile -Raw | ConvertFrom-Json).PSObject.Properties | ForEach-Object { $map[$_.Name] = $_.Value } }
function Get-Title([string]$id) { $p = $id.Substring(0, [Math]::Min(8, $id.Length)); if ($map.ContainsKey($p)) { $map[$p] } else { "Other ($p)" } }

# ---------- rows ----------
$rows = foreach ($kv in [UsageScan]::Totals.GetEnumerator()) {
  $p = $kv.Key.Split("`t"); $a = $kv.Value
  $pr = $price[$p[2]]
  if (-not $pr) { $unknownModels[$p[2]] = 1; $pr = $price['claude-sonnet-5-5'] }
  $cost = ($a.In * $pr[0] + $a.Out * $pr[1] + $a.CR * $pr[2] + $a.CW5 * $pr[3] + $a.CW1 * $pr[4]) / 1e6
  [pscustomobject]@{ Day = $p[0]; Session = $p[1]; Title = (Get-Title $p[1]); Model = $p[2]; In = $a.In; Out = $a.Out; CR = $a.CR; CW = $a.CW5 + $a.CW1; Cost = $cost; Msgs = $a.Msgs }
}

if (-not $Date) { $Date = [DateTime]::UtcNow.AddHours(8).ToString('yyyy-MM-dd') }
$d0 = [DateTime]::ParseExact($Date, 'yyyy-MM-dd', $null)
function Sum-Range([int]$fromOff, [int]$toOff) {
  $lo = $d0.AddDays($fromOff).ToString('yyyy-MM-dd'); $hi = $d0.AddDays($toOff).ToString('yyyy-MM-dd')
  $r = $rows | Where-Object { $_.Day -ge $lo -and $_.Day -le $hi }
  [pscustomobject]@{
    In = [long](($r | Measure-Object In -Sum).Sum); Out = [long](($r | Measure-Object Out -Sum).Sum)
    CR = [long](($r | Measure-Object CR -Sum).Sum); CW = [long](($r | Measure-Object CW -Sum).Sum)
    Cost = [double](($r | Measure-Object Cost -Sum).Sum); Rows = $r
  }
}
function Fmt-Tok([double]$n) { if ($n -ge 1e9) { '{0:N2}B' -f ($n / 1e9) } elseif ($n -ge 1e6) { '{0:N1}M' -f ($n / 1e6) } elseif ($n -ge 1e3) { '{0:N0}K' -f ($n / 1e3) } else { '{0:N0}' -f $n } }
function Total-Tok($s) { $s.In + $s.Out + $s.CR + $s.CW }

$today = Sum-Range 0 0
$wk = Sum-Range -6 0
$prev = Sum-Range -13 -7

$top = $today.Rows | Group-Object Title | ForEach-Object {
  [pscustomobject]@{ Title = $_.Name; Cost = ($_.Group | Measure-Object Cost -Sum).Sum; Tok = (($_.Group | Measure-Object In -Sum).Sum + ($_.Group | Measure-Object Out -Sum).Sum + ($_.Group | Measure-Object CR -Sum).Sum + ($_.Group | Measure-Object CW -Sum).Sum) }
} | Sort-Object Cost -Descending | Select-Object -First 5

$dayName = $d0.ToString('ddd d MMM yyyy', [Globalization.CultureInfo]::InvariantCulture)
$lines = New-Object System.Collections.Generic.List[string]
$lines.Add("Token report - $dayName")
$lines.Add(("Today: {0} tokens (in {1} / out {2} / cache {3}), est. cost `${4:N2}*" -f (Fmt-Tok (Total-Tok $today)), (Fmt-Tok $today.In), (Fmt-Tok $today.Out), (Fmt-Tok ($today.CR + $today.CW)), $today.Cost))
$lines.Add('Top sessions today:')
$i = 1
foreach ($t in $top) { $lines.Add(("{0}. {1} - `${2:N2} ({3})" -f $i, $t.Title, $t.Cost, (Fmt-Tok $t.Tok))); $i++ }
$from7 = $d0.AddDays(-6).ToString('d MMM', [Globalization.CultureInfo]::InvariantCulture)
$lines.Add(("Last 7 days ({0}-{1}): {2} tokens, est. `${3:N2}*" -f $from7, $d0.ToString('d MMM', [Globalization.CultureInfo]::InvariantCulture), (Fmt-Tok (Total-Tok $wk)), $wk.Cost))
if ($PlanPct) {
  $resetTxt = ''
  if ($PlanReset) { $rt = [DateTimeOffset]::Parse($PlanReset).ToOffset([TimeSpan]::FromHours(8)); $resetTxt = ', resets ' + $rt.ToString('ddd d MMM HH:mm', [Globalization.CultureInfo]::InvariantCulture) }
  $lines.Add(("Plan (Ultra): {0}% of this week's allowance used{1}" -f $PlanPct, $resetTxt))
}
if ($Weekly -or $d0.DayOfWeek -eq 'Friday') {
  $pt = Total-Tok $prev
  if ($pt -gt 0 -and $prev.Cost -gt 0) {
    $dc = ($wk.Cost - $prev.Cost) / $prev.Cost * 100; $dt = ((Total-Tok $wk) - $pt) / $pt * 100
    $lines.Add(("Week over week: cost {0:+0;-0}% (`${1:N2} vs `${2:N2}), tokens {3:+0;-0}% ({4} vs {5})" -f $dc, $wk.Cost, $prev.Cost, $dt, (Fmt-Tok (Total-Tok $wk)), (Fmt-Tok $pt)))
  } else { $lines.Add('Week over week: no data for the week before yet') }
}
$lines.Add('*estimate (API list price; we pay a flat plan)')
$report = $lines -join "`n"
$report

if ($unknownModels.Count) { Write-Warning ('Unpriced model(s) costed at Sonnet rates: ' + ($unknownModels.Keys -join ', ')) }
if ($lines.Count -gt 13) { Write-Warning 'report longer than 12 lines' }

if ($WriteLog) {
  $logFile = Join-Path $here 'token-log.md'
  $hdr = @('# Token log (one line per day, Malaysia time; cost = API-list-price estimate, flat plan)', '', '| Date | Tokens | In | Out | Cache | Est. cost USD | Top session | 7-day est. USD | Plan % |', '|---|---|---|---|---|---|---|---|---|')
  $existing = @(); if (Test-Path $logFile) { $existing = @(Get-Content $logFile | Where-Object { $_ -match '^\| 20\d\d-' -and $_ -notmatch ('^\| ' + $Date + ' ') }) }
  $topName = if ($top) { ($top | Select-Object -First 1).Title } else { '-' }
  $new = ('| {0} | {1} | {2} | {3} | {4} | {5:N2} | {6} | {7:N2} | {8} |' -f $Date, (Fmt-Tok (Total-Tok $today)), (Fmt-Tok $today.In), (Fmt-Tok $today.Out), (Fmt-Tok ($today.CR + $today.CW)), $today.Cost, $topName, $wk.Cost, $PlanPct)
  (($hdr + (@($existing) + $new | Sort-Object)) -join "`r`n") | Set-Content -Path $logFile -Encoding UTF8
}

if ($Detail) {
  "`n--- detail for $Date ($scanInfo) ---"
  $today.Rows | Sort-Object Cost -Descending | Format-Table Title, Model, In, Out, CR, CW, @{n='Cost';e={'{0:N2}' -f $_.Cost}}, Msgs -AutoSize | Out-String -Width 200
  "--- cost by model (7 days) ---"
  $wk.Rows | Group-Object Model | ForEach-Object { '{0}: ${1:N2}' -f $_.Name, ($_.Group | Measure-Object Cost -Sum).Sum }
  "--- per day (last 14) ---"
  $rows | Group-Object Day | Sort-Object Name -Descending | Select-Object -First 14 | ForEach-Object { '{0}: ${1:N2}' -f $_.Name, ($_.Group | Measure-Object Cost -Sum).Sum }
} else { Write-Host $scanInfo -ForegroundColor DarkGray }
