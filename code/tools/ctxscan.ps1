# ctxscan.ps1 (review session, 2026-12-07). Read-only. Shows, per day and per hour, how big a session's context is on each
# API call, how many calls each turn makes, and when it compacts. Reads usage numbers and turn markers only; prints no message text.
# Usage: powershell -NoProfile -ExecutionPolicy Bypass -File ctxscan.ps1 -Path <transcript .jsonl> [-TailMB 200] [-HourlyFrom yyyy-MM-dd]
# Transcripts: %USERPROFILE%\.claude\projects\<project folder>\<session uuid>.jsonl (uuid prefixes are in Token Report\sessions.json).
# Note: the 'compacts' column counts two marker lines per compaction, so halve it.
param([string]$Path, [long]$TailMB = 1200, [string]$HourlyFrom = '2026-12-03')
# Usage numbers and turn markers only; never prints message text.
Add-Type -TypeDefinition @'
using System; using System.Collections.Generic; using System.IO; using System.Text; using System.Globalization;
public static class CtxScan {
  public class D { public long Turns, Calls, Ctx, MinCtx = long.MaxValue, MaxCtx, OutFirst, OutMax, Compacts, CW, CR; public Dictionary<string,int> Src = new Dictionary<string,int>(); }
  public static SortedDictionary<string, D> Days = new SortedDictionary<string, D>();
  public static SortedDictionary<string, D> Hours = new SortedDictionary<string, D>();
  static Dictionary<string, long[]> Ids = new Dictionary<string, long[]>();   // id -> {outFirst,outMax}
  static string Str(string s, int from, string key) { int i = s.IndexOf(key, from, StringComparison.Ordinal); if (i < 0) return null; i += key.Length; int j = s.IndexOf('"', i); return j < 0 ? null : s.Substring(i, j - i); }
  static long Num(string s, int from, string key) { int i = s.IndexOf(key, from, StringComparison.Ordinal); if (i < 0) return 0; i += key.Length; long v = 0; while (i < s.Length && s[i] >= '0' && s[i] <= '9') { v = v * 10 + (s[i] - '0'); i++; } return v; }
  static D Get(SortedDictionary<string, D> m, string k) { D d; if (!m.TryGetValue(k, out d)) { d = new D(); m[k] = d; } return d; }
  static bool Day(string ts, out string day, out string hour) { day = hour = null; DateTime dt; if (ts == null || !DateTime.TryParse(ts, CultureInfo.InvariantCulture, DateTimeStyles.AdjustToUniversal | DateTimeStyles.AssumeUniversal, out dt)) return false; dt = dt.AddHours(8); day = dt.ToString("yyyy-MM-dd"); hour = dt.ToString("yyyy-MM-dd HH"); return true; }
  public static void Run(string path, long tailBytes, string hourlyFrom) {
    using (FileStream fs = new FileStream(path, FileMode.Open, FileAccess.Read, FileShare.ReadWrite | FileShare.Delete, 1 << 22)) {
      if (fs.Length > tailBytes) fs.Seek(-tailBytes, SeekOrigin.End);
      using (StreamReader sr = new StreamReader(fs, Encoding.UTF8, false, 1 << 22)) {
        if (fs.Position > 0) sr.ReadLine();
        string line;
        while ((line = sr.ReadLine()) != null) {
          if (line.Length < 20) continue;
          int head = Math.Min(line.Length, 400);
          string day, hour;
          if (line.IndexOf("\"usage\":{", StringComparison.Ordinal) >= 0 && line.IndexOf("\"type\":\"assistant\"", StringComparison.Ordinal) >= 0) {
            int m = line.IndexOf("\"message\":{", StringComparison.Ordinal); if (m < 0) continue;
            string model = Str(line, m, "\"model\":\""); if (string.IsNullOrEmpty(model) || model.StartsWith("<")) continue;
            string id = Str(line, m, "\"id\":\"msg_"); if (id == null) continue;
            int u = line.LastIndexOf("\"usage\":{", StringComparison.Ordinal);
            long outp = Num(line, u, "\"output_tokens\":");
            long[] rec;
            if (Ids.TryGetValue(id, out rec)) { if (outp > rec[1]) { if (Day(Str(line, 0, "\"timestamp\":\""), out day, out hour)) { Get(Days, day).OutMax += outp - rec[1]; } rec[1] = outp; } continue; }
            if (!Day(Str(line, 0, "\"timestamp\":\""), out day, out hour)) continue;
            long inp = Num(line, u, "\"input_tokens\":"), cr = Num(line, u, "\"cache_read_input_tokens\":"), cc = Num(line, u, "\"cache_creation_input_tokens\":");
            long ctx = inp + cr + cc;
            Ids[id] = new long[] { outp, outp };
            D d = Get(Days, day); d.Calls++; d.Ctx += ctx; d.CW += cc; d.CR += cr; if (ctx < d.MinCtx) d.MinCtx = ctx; if (ctx > d.MaxCtx) d.MaxCtx = ctx; d.OutFirst += outp; d.OutMax += outp;
            if (string.CompareOrdinal(day, hourlyFrom) >= 0) { D h = Get(Hours, hour); h.Calls++; h.Ctx += ctx; h.CW += cc; if (ctx < h.MinCtx) h.MinCtx = ctx; if (ctx > h.MaxCtx) h.MaxCtx = ctx; }
          } else if (line.IndexOf("\"type\":\"user\"", StringComparison.Ordinal) >= 0 && line.IndexOf("\"turnOrigin\":", StringComparison.Ordinal) >= 0) {
            if (!Day(Str(line, 0, "\"timestamp\":\""), out day, out hour)) continue;
            D d = Get(Days, day); d.Turns++;
            string src = (Str(line, 0, "\"turnOrigin\":\"") ?? "?") + "/" + (Str(line, 0, "\"wakeupSource\":\"") ?? "-") + "/" + (Str(line, 0, "\"promptSource\":\"") ?? "-");
            int c; d.Src.TryGetValue(src, out c); d.Src[src] = c + 1;
            if (string.CompareOrdinal(day, hourlyFrom) >= 0) Get(Hours, hour).Turns++;
            if (line.IndexOf("\"isCompactSummary\":true", StringComparison.Ordinal) >= 0) d.Compacts++;
          } else if (line.IndexOf("compact_boundary", 0, head, StringComparison.Ordinal) >= 0 || line.IndexOf("\"isCompactSummary\":true", StringComparison.Ordinal) >= 0) {
            if (Day(Str(line, 0, "\"timestamp\":\""), out day, out hour)) { Get(Days, day).Compacts++; if (string.CompareOrdinal(day, hourlyFrom) >= 0) Get(Hours, hour).Compacts++; }
          }
        }
      }
    }
  }
}
'@
[CtxScan]::Run($Path, $TailMB * 1MB, $HourlyFrom)
"== $(Split-Path $Path -Leaf)  (tail $TailMB MB)"
"day         turns calls c/turn ctxAvgK minK maxK  CW_M   outFirstK outMaxK compacts  sources"
foreach ($kv in [CtxScan]::Days.GetEnumerator()) { $d = $kv.Value; if ($d.Calls -eq 0) { continue }
  $src = ($d.Src.GetEnumerator() | Sort-Object Value -Descending | ForEach-Object { "$($_.Key)=$($_.Value)" }) -join ' '
  "{0}  {1,5} {2,5} {3,5:N1} {4,7:N0} {5,5:N0} {6,5:N0} {7,5:N1} {8,9:N0} {9,7:N0} {10,5}     {11}" -f $kv.Key, $d.Turns, $d.Calls, ($d.Calls / [math]::Max(1, $d.Turns)), ($d.Ctx / $d.Calls / 1000), ($d.MinCtx / 1000), ($d.MaxCtx / 1000), ($d.CW / 1e6), ($d.OutFirst / 1000), ($d.OutMax / 1000), $d.Compacts, $src }
"-- hourly from ${HourlyFrom} - hour turns calls ctxAvgK minK maxK CW_K compacts"
foreach ($kv in [CtxScan]::Hours.GetEnumerator()) { $d = $kv.Value; if ($d.Calls -eq 0) { continue }
  "{0}  {1,3} {2,4} {3,6:N0} {4,5:N0} {5,5:N0} {6,6:N0} {7}" -f $kv.Key, $d.Turns, $d.Calls, ($d.Ctx / $d.Calls / 1000), ($d.MinCtx / 1000), ($d.MaxCtx / 1000), ($d.CW / 1000), $(if ($d.Compacts) { "COMPACT x$($d.Compacts)" } else { '' }) }
