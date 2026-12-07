# CS store: housekeeping verbs (SPEC.md 1.1, section 5, "Housekeeping"): import, health, backup, restore,
# report, export, deploy, roster sync. Main and Review only (health: anyone). They work whatever the switch says.

$script:CsTables   = @('meta', 'roster', 'file_seen', 'claims', 'locks', 'replies', 'followups', 'approvals', 'assignments', 'questions', 'events', 'crons', 'backups', 'deployed', 'import_raw')
# Rows are only ever added to these, so a backup can be compared with the live database exactly.
$script:CsIdTables = @('claims', 'replies', 'followups', 'approvals', 'assignments', 'questions', 'events', 'backups', 'import_raw')
# health thresholds, in minutes (the SPEC names the checks, not the limits; see README.md)
$script:CsAlertLocalMin   = 125     # two missed 55-minute snapshots
$script:CsAlertOffsiteMin = 510     # two missed 4-hour offsite backups
$script:CsAlertVerifyMin  = 2940    # 49 hours without a restore test
$script:CsAlertImportMin  = 65      # two missed 30-minute imports

# ================================================================ import

function Get-CsAtUtc([string]$At) { $d = ConvertFrom-CsT $At; if ($null -eq $d) { return $null }; return (Format-CsUtc $d) }

# Reads one old file (read-only) and loads the lines whose hash is not yet in import_raw for that file.
# Lines the tool appended itself are already there (parsed = 2), so they are never loaded twice.
function Import-CsOneFile([string]$Session, [string]$Rel, [string]$Type, [bool]$IfChanged = $false) {
  $c = $script:Cs; $db = $c.Db
  $stat = @{ Rel = $Rel; New = 0; Parsed = 0; Unparsed = 0; Other = 0; Missing = $false; Skipped = $false }
  $path = Join-Path $c.Root $Rel
  if (-not [IO.File]::Exists($path)) { $stat.Missing = $true; return $stat }
  $fi = New-Object IO.FileInfo($path)
  $sig = [string]$fi.Length + '|' + [string]$fi.LastWriteTimeUtc.Ticks
  $sigKey = 'import_sig:' + $Rel
  # check-start and assign list call this at every check: an unchanged file costs one small query
  if ($IfChanged -and ((Get-CsMeta $sigKey) -ceq $sig)) { $stat.Skipped = $true; return $stat }

  $lines = Get-CsLines (Read-CsFile $path)
  $known = New-Object 'System.Collections.Generic.HashSet[string]'
  foreach ($r in $db.Query('SELECT DISTINCT hash FROM import_raw WHERE file=?1', @($Rel))) { [void]$known.Add($r[0]) }
  $new = New-Object System.Collections.ArrayList
  $prevWasNew = $false
  for ($i = 0; $i -lt $lines.Length; $i++) {
    $t = $lines[$i]
    if (-not $t.Trim()) { continue }
    $h = Get-CsHash $t
    if ($known.Contains($h)) { $prevWasNew = $false; continue }
    [void]$known.Add($h)
    [void]$new.Add(@{ No = ($i + 1); Text = $t; Hash = $h; Follows = $prevWasNew })
    $prevWasNew = $true
  }

  $state = @{ LastEvent = $null; LastAt = $null }
  # Short transactions: a first import of a long file must not hold the write lock for seconds.
  for ($start = 0; $start -lt $new.Count; $start += 300) {
    $end = [Math]::Min($new.Count, $start + 300)
    $db.Begin()
    try {
      for ($j = $start; $j -lt $end; $j++) { Import-CsLine $Session $Rel $Type $new[$j] $state $stat }
      $db.Commit()
    } catch { $db.Rollback(); throw }
  }
  Set-CsMeta $sigKey $sig
  return $stat
}

function Import-CsLine([string]$Session, [string]$Rel, [string]$Type, $Item, $State, $Stat) {
  $c = $script:Cs; $db = $c.Db
  $t = $Item.Text; $tt = $t.Trim()
  $parsed = 3; $table = $null; $rowId = $null
  $dated = $tt -match '^(?:-\s+)?(?:\*\*)?\d{4}-\d{2}-\d{2}'

  if ($Type -eq 'claims' -and $dated) {
    $parsed = 0
    $m = $script:CsClaimRx.Match($tt)
    $parts = @(); if ($m.Success) { $parts = @($script:CsMidSplitRx.Split($m.Groups[2].Value)) }
    if ($m.Success -and $parts.Count -ge 2 -and $parts[1].Trim()) {
      $at = $m.Groups[1].Value + ':00'
      $plat = Get-CsPlatformLoose $parts[0]; if (-not $plat) { $plat = (Get-CsInline $parts[0] 60).ToLowerInvariant() }
      $cust = $parts[1].Trim(); $key = Get-CsKey $plat $cust
      $isRelease = $false
      for ($k = 2; $k -lt $parts.Count; $k++) { if ($parts[$k] -match '^\s*released') { $isRelease = $true } }
      $table = 'claims'; $parsed = 1
      if ($isRelease -and $parts[2] -match '^\s*released') {
        # a separate release line: it ends the claim above it, it is not a claim itself
        $rowId = $db.Scalar('SELECT id FROM claims WHERE session=?1 AND key=?2 AND released_at IS NULL AND created_at<=?3 ORDER BY id DESC LIMIT 1', @($Session, $key, $at))
        if ($rowId) { [void]$db.Exec('UPDATE claims SET released_at=?1 WHERE id=?2', @($at, [long]$rowId)) }
      } else {
        $releasedAt = $null; if ($isRelease) { $releasedAt = $at }      # the hand-edited shape: "... - released (reason)" on the claim line itself
        [void]$db.Exec("INSERT INTO claims(key, platform, customer, session, purpose, created_at, created_utc, until_at, released_at, source) VALUES(?1, ?2, ?3, ?4, 'auto-reply', ?5, ?6, ?7, ?8, 'import')",
          @($key, $plat, $cust, $Session, $at, (Get-CsAtUtc $at), (Format-CsT (ConvertFrom-CsT $at).AddMinutes(10)), $releasedAt))
        $rowId = $db.LastId()
      }
    }
  }
  elseif ($Type -eq 'auto-replies' -and $dated) {
    $parsed = 0
    $m = $script:CsClaimRx.Match($tt)
    if ($m.Success) {
      $rest = $m.Groups[2].Value
      $si = $rest.IndexOf('sent: "')
      if ($si -gt 0) {
        $head = @($script:CsMidSplitRx.Split($rest.Substring(0, $si).TrimEnd().TrimEnd($script:CsMid[0]).TrimEnd()))
        $body = $rest.Substring($si + 7)
        $sep = '"' + $script:CsDot + 'why: '
        $wi = $body.IndexOf($sep)
        $text = $null; $why = ''
        if ($wi -ge 0) { $text = $body.Substring(0, $wi); $why = $body.Substring($wi + $sep.Length) }
        elseif ($body.TrimEnd().EndsWith('"')) { $text = $body.TrimEnd(); $text = $text.Substring(0, $text.Length - 1) }
        if ($null -ne $text -and $head.Count -ge 2 -and $head[1].Trim()) {
          $at = $m.Groups[1].Value + ':00'
          $plat = Get-CsPlatformLoose $head[0]; if (-not $plat) { $plat = (Get-CsInline $head[0] 60).ToLowerInvariant() }
          $cust = $head[1].Trim()
          $unread = 0; $tail = ' ' + $script:CsArrow + ' unread'
          if ($why.TrimEnd().EndsWith($tail)) { $unread = 1; $why = $why.TrimEnd(); $why = $why.Substring(0, $why.Length - $tail.Length) }
          $lever = $null; $lm = [regex]::Match($why, '\[LEVER:([^\]]+)\]'); if ($lm.Success) { $lever = $lm.Groups[1].Value }
          [void]$db.Exec("INSERT INTO replies(at, at_utc, session, platform, customer, key, kind, text, why, lever, unread, source) VALUES(?1, ?2, ?3, ?4, ?5, ?6, 'automatic', ?7, ?8, ?9, ?10, 'import')",
            @($at, (Get-CsAtUtc $at), $Session, $plat, $cust, (Get-CsKey $plat $cust), $text, $why, $lever, $unread))
          $rowId = $db.LastId(); $table = 'replies'; $parsed = 1
        }
      }
    }
  }
  elseif ($Type -eq 'approvals' -and $dated) {
    $parsed = 0
    $cells = @($tt.Split('|') | ForEach-Object { $_.Trim() })
    $at = $null
    $tm = [regex]::Match($cells[0], '^(?:-\s+)?(\d{4}-\d{2}-\d{2} \d{2}:\d{2})$')
    if ($tm.Success -and (ConvertFrom-CsT $tm.Groups[1].Value)) { $at = $tm.Groups[1].Value + ':00' }
    $outcome = ''; if ($cells.Count -ge 5) { $outcome = $cells[4].ToLowerInvariant(); if ($outcome -eq 'no answer') { $outcome = 'no-answer' } }
    if ($at -and $cells.Count -ge 5 -and $cells[1] -and $cells[3] -and (@('approved', 'edited', 'rejected', 'no-answer') -contains $outcome)) {
      $plat = Get-CsPlatformLoose $cells[2]; if (-not $plat) { $plat = (Get-CsInline $cells[2] 60).ToLowerInvariant() }
      $note = ''; if ($cells.Count -gt 5) { $note = ($cells[5..($cells.Count - 1)] -join ' | ') }
      [void]$db.Exec("INSERT INTO approvals(at, at_utc, session, platform, customer, key, type, outcome, note, source) VALUES(?1, ?2, ?3, ?4, ?5, ?6, ?7, ?8, ?9, 'import')",
        @($at, (Get-CsAtUtc $at), $Session, $plat, $cells[1], (Get-CsKey $plat $cells[1]), $cells[3].ToLowerInvariant(), $outcome, $note))
      $rowId = $db.LastId(); $table = 'approvals'; $parsed = 1
      $State.LastAt = $at
    } else {
      # A line we cannot read might be an "edited" or a "rejected": it stops every run of this session.
      $mark = $at
      if (-not $mark) { $lead = [regex]::Match($tt, '^(?:-\s+)?(\d{4}-\d{2}-\d{2})'); $d0 = ConvertFrom-CsT $lead.Groups[1].Value; if ($d0) { $mark = (Format-CsT $d0.AddHours(23).AddMinutes(59)) } }
      if (-not $mark) { $mark = $State.LastAt }
      if (-not $mark) { $mark = $c.NowS }
      [void]$db.Exec("INSERT INTO approvals(at, at_utc, session, platform, customer, key, type, outcome, note, source) VALUES(?1, ?2, ?3, '', '', '', '', 'unparsed', 'approvals.md line the importer could not read', 'import')",
        @($mark, (Get-CsAtUtc $mark), $Session))
      $rowId = $db.LastId(); $table = 'approvals'
    }
  }
  elseif ($Type -eq 'assignments' -and $t.StartsWith('- ')) {
    $parsed = 0
    $m = $script:CsClaimRx.Match($tt)
    if ($m.Success) {
      $rest = $m.Groups[2].Value
      $di = $rest.IndexOf($script:CsDot)
      if ($di -gt 0) {
        $to = Find-CsRoster $rest.Substring(0, $di)
        $rem = $rest.Substring($di + 3)
        if ($to -and $rem.Trim()) {
          $kind = $rem.Trim(); $cust = $null; $text = ''
          $pi = $rem.IndexOf(' | '); $d2 = $rem.IndexOf($script:CsDot)
          if ($pi -ge 0 -and ($d2 -lt 0 -or $pi -lt $d2)) { $kind = $rem.Substring(0, $pi).Trim(); $text = $rem.Substring($pi + 3) }      # the hand-written shape
          elseif ($d2 -ge 0) {
            $kind = $rem.Substring(0, $d2).Trim(); $after = $rem.Substring($d2 + 3)
            $d3 = $after.IndexOf($script:CsDot)
            if ($d3 -ge 0) { $cust = $after.Substring(0, $d3).Trim(); $text = $after.Substring($d3 + 3) } else { $text = $after }
          }
          $at = $m.Groups[1].Value + ':00'
          # History must not flood a session at its switch: an assignment already a day old when it is
          # first imported is recorded as handled. Newer ones stay open for the session to see.
          $handledAt = $null; $handledNote = $null
          if ((ConvertFrom-CsT $at) -lt $c.Now.AddHours(-24)) { $handledAt = $at; $handledNote = 'imported history' }
          [void]$db.Exec("INSERT INTO assignments(at, at_utc, to_session, by_session, kind, customer, text, handled_at, handled_note, source) VALUES(?1, ?2, ?3, ?4, ?5, ?6, ?7, ?8, ?9, 'import')",
            @($at, (Get-CsAtUtc $at), $to.name, $Session, $kind, $cust, $text, $handledAt, $handledNote))
          $rowId = $db.LastId(); $table = 'assignments'; $parsed = 1
        }
      }
    }
  }
  elseif ($Type -eq 'log') {
    if ($t.StartsWith('- ')) {
      $parsed = 0
      $m = [regex]::Match($tt, ('^- (?:\*\*)?(\d{4}-\d{2}-\d{2})(?: (\d{2}:\d{2}))?(?:\*\*)?\s+' + $script:CsMid + '\s+(.*)$'))
      $State.LastEvent = $null
      if ($m.Success) {
        $at = $m.Groups[1].Value + ' 00:00:00'; if ($m.Groups[2].Success) { $at = $m.Groups[1].Value + ' ' + $m.Groups[2].Value + ':00' }
        if (ConvertFrom-CsT $at) {
          $sum = $m.Groups[3].Value
          $kind = 'note'
          if ($sum.Contains('Sign-in needed')) { $kind = 'signin' } elseif ($sum.Contains('Needs human')) { $kind = 'needs-human' }
          [void]$db.Exec("INSERT INTO events(at, at_utc, session, kind, summary, source) VALUES(?1, ?2, ?3, ?4, ?5, 'import')", @($at, (Get-CsAtUtc $at), $Session, $kind, $sum))
          $rowId = $db.LastId(); $table = 'events'; $parsed = 1
          $State.LastEvent = $rowId
        }
      }
    } elseif ($t -match '^\s' -and $Item.Follows -and $State.LastEvent) {
      # a wrapped entry: the indented line belongs to the entry above it
      [void]$db.Exec("UPDATE events SET summary = summary || ' ' || ?1 WHERE id=?2", @($tt, $State.LastEvent))
      $rowId = $State.LastEvent; $table = 'events'
    } else { $State.LastEvent = $null }
  }

  [void]$db.Exec('INSERT INTO import_raw(session, file, line_no, hash, text, parsed, row_table, row_id, imported_at) VALUES(?1, ?2, ?3, ?4, ?5, ?6, ?7, ?8, ?9)',
    @($Session, $Rel, $Item.No, $Item.Hash, $t, $parsed, $table, $rowId, $c.NowS))
  $Stat.New++
  if ($parsed -eq 1) { $Stat.Parsed++ } elseif ($parsed -eq 0) { $Stat.Unparsed++ } else { $Stat.Other++ }
}

# The old files of one session that hold records, with the parser each needs.
function Get-CsSessionFiles($Row) {
  $list = New-Object System.Collections.ArrayList
  if (-not $Row.folder) { return ,$list }
  [void]$list.Add(@{ Rel = ($Row.folder + '\claims.md'); Type = 'claims' })
  [void]$list.Add(@{ Rel = ($Row.folder + '\auto-replies.md'); Type = 'auto-replies' })
  [void]$list.Add(@{ Rel = ($Row.folder + '\approvals.md'); Type = 'approvals' })
  if ($Row.log_file) { [void]$list.Add(@{ Rel = ($Row.folder + '\' + $Row.log_file); Type = 'log' }) }
  return ,$list
}

function Invoke-CsImport {
  $c = $script:Cs
  $todo = New-Object System.Collections.ArrayList; $seen = @{}
  foreach ($r in $c.Roster) {
    if (-not $r.active) { continue }
    foreach ($f in (Get-CsSessionFiles $r)) { if (-not $seen.ContainsKey($f.Rel)) { $seen[$f.Rel] = $true; [void]$todo.Add(@{ Session = $r.name; Rel = $f.Rel; Type = $f.Type }) } }
  }
  if (-not $seen.ContainsKey($script:CsAssignRel)) { [void]$todo.Add(@{ Session = 'WhatsApp check'; Rel = $script:CsAssignRel; Type = 'assignments' }) }
  $files = 0; $new = 0; $parsed = 0; $unparsed = 0; $other = 0
  $notes = New-Object System.Collections.ArrayList
  foreach ($f in $todo) {
    try {
      $s = Import-CsOneFile $f.Session $f.Rel $f.Type $false
      if ($s.Missing) { continue }
      $files++; $new += $s.New; $parsed += $s.Parsed; $unparsed += $s.Unparsed; $other += $s.Other
      if ($s.Unparsed -gt 0) { [void]$notes.Add(@('- unparsed: ' + $s.Unparsed + ' in ' + $f.Rel)) }
    } catch {
      [void]$notes.Add(@('- error: could not read ' + $f.Rel + ' (' + (Get-CsInline $_.Exception.GetBaseException().Message 80) + ')'))
    }
  }
  Set-CsMeta 'import_last_run' $c.NowS
  Set-CsMeta 'import_last_result' ("files $files, new $new, parsed $parsed, unparsed $unparsed")
  Say-KV 'files_read' $files
  Say-KV 'lines_new' $new
  Say-KV 'parsed' $parsed
  Say-KV 'unparsed' $unparsed
  Say-KV 'not_records' $other
  Say-List 'notes' $notes
}

# ================================================================ backup / restore

function Get-CsSnapDir { return (Join-Path $script:Cs.Store 'snapshots') }
function Get-CsOffsiteDir { return (Join-Path $script:Cs.Root 'AUTO-REPLY\Store-backups') }

# Backups named cs-yyyyMMdd-HHmm[-n].db, oldest first. The time comes from the name, not the file date,
# so a copied or synced file keeps its true age.
function Get-CsBackupFiles([string]$Dir) {
  $list = New-Object System.Collections.ArrayList
  if (-not [IO.Directory]::Exists($Dir)) { return ,$list }
  foreach ($p in [IO.Directory]::GetFiles($Dir, 'cs-*.db')) {
    $m = [regex]::Match([IO.Path]::GetFileName($p), '^cs-(\d{8})-(\d{4})(?:-(\d+))?\.db$')
    if (-not $m.Success) { continue }
    $t = [DateTime]::MinValue
    if (-not [DateTime]::TryParseExact($m.Groups[1].Value + $m.Groups[2].Value, 'yyyyMMddHHmm', $script:CsInv, [Globalization.DateTimeStyles]::None, [ref]$t)) { continue }
    $seq = 1; if ($m.Groups[3].Success) { $seq = [int]$m.Groups[3].Value }
    [void]$list.Add(@{ Path = $p; Name = [IO.Path]::GetFileName($p); Time = $t; Seq = $seq; Sort = ($t.ToString('yyyyMMddHHmm') + '-' + $seq.ToString('0000')) })
  }
  $sorted = New-Object System.Collections.ArrayList
  foreach ($x in ($list | Sort-Object { $_.Sort })) { [void]$sorted.Add($x) }
  return ,$sorted
}

function Get-CsNewest($Files) { if ($Files.Count -eq 0) { return $null }; return $Files[$Files.Count - 1] }

function Get-CsFreeName([string]$Dir) {
  $base = 'cs-' + $script:Cs.Now.ToString('yyyyMMdd-HHmm', $script:CsInv)
  $name = $base + '.db'; $n = 1
  while ([IO.File]::Exists((Join-Path $Dir $name))) { $n++; $name = $base + '-' + $n + '.db' }
  return $name
}

# Opens a COPY for checking (never the live file) and returns what the check and the row counts say.
function Test-CsDbFile([string]$Path, [string]$Pragma) {
  $res = @{ Ok = $false; Message = ''; Counts = @{}; MaxId = @{} }
  $x = $null
  try {
    $x = New-Object CsDb($Path, $true)
    $rows = $x.Query("PRAGMA $Pragma", $null)
    if ($rows.Length -ne 1 -or $rows[0][0] -ne 'ok') { $first = ''; if ($rows.Length -gt 0) { $first = $rows[0][0] }; $res.Message = "$Pragma says: " + (Get-CsInline $first 120); return $res }
    foreach ($t in $script:CsTables) {
      $res.Counts[$t] = [long]$x.Scalar("SELECT COUNT(*) FROM $t", $null)
      if ($script:CsIdTables -contains $t) { $res.MaxId[$t] = [long]$x.Scalar("SELECT COALESCE(MAX(id), 0) FROM $t", $null) }
    }
    $res.Ok = $true
  } catch {
    $res.Message = Get-CsInline $_.Exception.GetBaseException().Message 160
  } finally { if ($x) { $x.Dispose() } }
  return $res
}

# A snapshot is always a consistent copy made by SQLite itself (VACUUM INTO), never a file copy of the
# live database. It is written under a .tmp name, checked, then renamed, so a half-made file is never "the newest".
function New-CsSnapshot {
  $c = $script:Cs; $db = $c.Db
  $dir = Get-CsSnapDir
  if (-not [IO.Directory]::Exists($dir)) { [void][IO.Directory]::CreateDirectory($dir) }
  $name = Get-CsFreeName $dir
  $final = Join-Path $dir $name; $tmp = $final + '.tmp'
  foreach ($old in @($tmp, ($tmp + '-wal'), ($tmp + '-shm'))) { if ([IO.File]::Exists($old)) { [IO.File]::Delete($old) } }
  [void]$db.Exec('VACUUM INTO ?1', @($tmp))
  $chk = Test-CsDbFile $tmp 'quick_check'
  foreach ($side in @(($tmp + '-wal'), ($tmp + '-shm'))) { if ([IO.File]::Exists($side)) { try { [IO.File]::Delete($side) } catch { } } }
  if (-not $chk.Ok) { try { [IO.File]::Delete($tmp) } catch { }; Fail 'snapshot-bad' ('the new snapshot failed its check: ' + $chk.Message) }
  [IO.File]::Move($tmp, $final)
  $bytes = (New-Object IO.FileInfo($final)).Length
  [void]$db.Exec("INSERT INTO backups(at, kind, file, bytes) VALUES(?1, 'local', ?2, ?3)", @($c.NowS, $name, $bytes))
  $files = Get-CsBackupFiles $dir
  $pruned = 0
  for ($i = 0; $i -lt ($files.Count - 48); $i++) { try { [IO.File]::Delete($files[$i].Path); $pruned++ } catch { } }
  return @{ Name = $name; Path = $final; Bytes = $bytes; Pruned = $pruned; Counts = $chk.Counts }
}

function New-CsOffsite {
  $c = $script:Cs
  $snap = New-CsSnapshot
  $dir = Get-CsOffsiteDir
  if (-not [IO.Directory]::Exists($dir)) { [void][IO.Directory]::CreateDirectory($dir) }
  $name = Get-CsFreeName $dir
  $final = Join-Path $dir $name; $tmp = $final + '.tmp'
  # copy under a .tmp name, then rename: OneDrive never syncs a half-written backup
  [IO.File]::Copy($snap.Path, $tmp, $true)
  [IO.File]::Move($tmp, $final)
  [void]$c.Db.Exec("INSERT INTO backups(at, kind, file, bytes) VALUES(?1, 'offsite', ?2, ?3)", @($c.NowS, $name, $snap.Bytes))
  $deleted = 0; $cut = $c.Now.AddDays(-7)
  foreach ($f in (Get-CsBackupFiles $dir)) { if ($f.Time -lt $cut) { try { [IO.File]::Delete($f.Path); $deleted++ } catch { } } }
  foreach ($p in [IO.Directory]::GetFiles($dir, 'cs-*.db.tmp')) { if ([IO.File]::GetLastWriteTimeUtc($p) -lt [DateTime]::UtcNow.AddDays(-1)) { try { [IO.File]::Delete($p) } catch { } } }
  return @{ Snap = $snap; Name = $name; Path = $final; Deleted = $deleted }
}

function Say-CsSnapshot($Snap) {
  Say-KV 'snapshot' $Snap.Name
  Say-KV 'snapshot_bytes' $Snap.Bytes
  if ($Snap.Pruned -gt 0) { Say-KV 'snapshots_pruned' $Snap.Pruned }
}

function Say-CsOffsite($Off) {
  Say-CsSnapshot $Off.Snap
  Say-KV 'offsite' $Off.Name
  Say-KV 'offsite_bytes' $Off.Snap.Bytes
  foreach ($t in $script:CsTables) { Say ('rows ' + $t + ': ' + $Off.Snap.Counts[$t]) }
  if ($Off.Deleted -gt 0) { Say-KV 'offsite_deleted_older_than_7_days' $Off.Deleted }
}

function Invoke-CsBackupLocal { Say-CsSnapshot (New-CsSnapshot) }
function Invoke-CsBackupOffsite { Say-CsOffsite (New-CsOffsite) }

# The restore test: the newest offsite backup is copied to a temporary folder, checked, and compared
# with the live database. Returns 'PASS' or 'FAIL <reason>' and stores the result for health.
function Invoke-CsVerifyCore {
  $c = $script:Cs; $db = $c.Db
  $result = 'PASS'; $file = $null
  $newest = Get-CsNewest (Get-CsBackupFiles (Get-CsOffsiteDir))
  if (-not $newest) { $result = 'FAIL no offsite backup found' }
  else {
    $file = $newest.Name
    $tmpDir = Join-Path ([IO.Path]::GetTempPath()) ('cs-store-verify-' + [Guid]::NewGuid().ToString('N').Substring(0, 12))
    try {
      [void][IO.Directory]::CreateDirectory($tmpDir)
      $copy = Join-Path $tmpDir 'restored.db'
      [IO.File]::Copy($newest.Path, $copy, $true)
      $chk = Test-CsDbFile $copy 'integrity_check'
      if (-not $chk.Ok) { $result = 'FAIL ' + $chk.Message }
      else {
        foreach ($t in $script:CsIdTables) {
          # rows are only added to these tables, so every row of the backup must still be in the live database
          $live = [long]$db.Scalar("SELECT COUNT(*) FROM $t", $null)
          $liveUpTo = [long]$db.Scalar("SELECT COUNT(*) FROM $t WHERE id<=?1", @($chk.MaxId[$t]))
          if ($chk.Counts[$t] -gt $live) { $result = "FAIL table $t is ahead of the live database (backup $($chk.Counts[$t]), live $live)"; break }
          if ($chk.Counts[$t] -ne $liveUpTo) { $result = "FAIL table $t differs (backup $($chk.Counts[$t]) rows, live has $liveUpTo up to the same id)"; break }
        }
      }
    } catch { $result = 'FAIL ' + (Get-CsInline $_.Exception.GetBaseException().Message 160) }
    finally { try { if ([IO.Directory]::Exists($tmpDir)) { [IO.Directory]::Delete($tmpDir, $true) } } catch { } }
  }
  [void]$db.Exec("INSERT INTO backups(at, kind, file, verify_result) VALUES(?1, 'verify', ?2, ?3)", @($c.NowS, $file, $result))
  return $result
}

function Invoke-CsBackupVerify {
  $r = Invoke-CsVerifyCore
  Say ('restore test: ' + $r)
  if ($r -ne 'PASS') { $script:Cs.ExitCode = 1; $script:Cs.FirstLine = 'ERR restore-test-failed ' + $r.Substring(5) }
}

# The one command the 30-minute watchdog job runs.
function Invoke-CsBackupAuto {
  $c = $script:Cs; $did = $false
  $local = Get-CsNewest (Get-CsBackupFiles (Get-CsSnapDir))
  $off = Get-CsNewest (Get-CsBackupFiles (Get-CsOffsiteDir))
  $localDue = (-not $local) -or (($c.Now - $local.Time).TotalMinutes -gt 55)
  $offDue = (-not $off) -or (($c.Now - $off.Time).TotalMinutes -gt 235)
  if ($offDue) {
    Say-CsOffsite (New-CsOffsite); $did = $true      # an offsite backup starts with a local snapshot, so it covers both
    $today = $c.Now.ToString('yyyy-MM-dd', $script:CsInv)
    if ($c.Now.TimeOfDay -ge [TimeSpan]::FromHours(3) -and ((Get-CsMeta 'verify_day') -ne $today)) {
      $r = Invoke-CsVerifyCore
      Say ('restore test: ' + $r)
      # a failed test is tried again at the next offsite backup, and health keeps alerting until one passes
      if ($r -eq 'PASS') { Set-CsMeta 'verify_day' $today } else { $c.ExitCode = 1; $c.FirstLine = 'ERR restore-test-failed ' + $r.Substring(5) }
    }
  } elseif ($localDue) { Say-CsSnapshot (New-CsSnapshot); $did = $true }
  $last = ConvertFrom-CsT ([string](Get-CsMeta 'export_last'))
  if ($null -eq $last -or ($c.Now - $last).TotalMinutes -ge 30 -or $last -gt $c.Now) {
    $n = Export-CsViews
    Say ("views: regenerated ($n files changed)"); $did = $true
  }
  if (-not $did) { Say 'nothing due' }
}

function Invoke-CsRestore {
  $c = $script:Cs; $d = $c.In
  $snap = (Get-InStr $d 'snapshot' -Required -Max 400).Trim()
  $to = (Get-InStr $d 'to' -Required -Max 400).Trim()
  $src = $null
  if ([IO.Path]::IsPathRooted($snap)) { if ([IO.File]::Exists($snap)) { $src = $snap } }
  else {
    foreach ($dir in @((Get-CsSnapDir), (Get-CsOffsiteDir))) { $p = Join-Path $dir ([IO.Path]::GetFileName($snap)); if (-not $src -and [IO.File]::Exists($p)) { $src = $p } }
  }
  if (-not $src) { Fail 'not-found' 'snapshot not found (give a file name from snapshots\ or Store-backups\, or a full path)' }
  if (-not [IO.Path]::IsPathRooted($to)) { Fail 'bad-field' 'to must be a full path' }
  $toFull = [IO.Path]::GetFullPath($to)
  $live = [IO.Path]::GetFullPath((Join-Path $c.Store 'cs.db'))
  # Never onto the live database, never over any existing file. Putting a restored file in place is
  # the manual procedure in README.md.
  if ($toFull -ieq $live -or $toFull -ieq ($live + '-wal') -or $toFull -ieq ($live + '-shm')) { Fail 'refused' 'restore never writes over the live database' }
  if ([IO.File]::Exists($toFull) -or [IO.Directory]::Exists($toFull)) { Fail 'refused' 'the "to" path already exists: restore only writes a new file' }
  if (-not [IO.Directory]::Exists([IO.Path]::GetDirectoryName($toFull))) { Fail 'bad-field' 'the folder of "to" does not exist' }
  [IO.File]::Copy($src, $toFull, $false)
  $chk = Test-CsDbFile $toFull 'integrity_check'
  foreach ($side in @(($toFull + '-wal'), ($toFull + '-shm'))) { if ([IO.File]::Exists($side)) { try { [IO.File]::Delete($side) } catch { } } }
  if (-not $chk.Ok) { try { [IO.File]::Delete($toFull) } catch { }; Fail 'restore-check-failed' ($chk.Message + ' (the copy was removed)') }
  Say-KV 'restored_from' ([IO.Path]::GetFileName($src))
  Say-KV 'restored_to' $toFull
  Say 'integrity_check: ok'
  foreach ($t in $script:CsTables) { Say ('rows ' + $t + ': ' + $chk.Counts[$t]) }
  Say 'next: this file is NOT in use. To put it in place follow "Restoring" in README.md.'
}

# ================================================================ health

function Invoke-CsHealth {
  $c = $script:Cs; $db = $c.Db; $now = $c.Now
  $alerts = New-Object System.Collections.ArrayList
  if (-not $db.Scalar("SELECT 1 FROM sqlite_master WHERE type='table' AND name='meta'", $null)) { Fail 'no-schema' 'cs.db has no tables yet' }
  $qc = $db.Query('PRAGMA quick_check', $null)
  if ($qc.Length -eq 1 -and $qc[0][0] -eq 'ok') { Say 'quick_check: ok' }
  else { Say 'quick_check: FAILED'; [void]$alerts.Add('the database failed quick_check: set global: OFF and restore from a backup (README.md)') }
  Say-KV 'schema_version' (Get-CsMeta 'schema_version')
  $created = ConvertFrom-CsT ([string](Get-CsMeta 'created_at')); if ($null -eq $created) { $created = $now }

  $found = 'no file, so OFF'; if ($c.Switch.Found) { $found = 'from STORE-STATUS.md' }
  Say ('switch: global ' + $c.Switch.Global + ' (' + $found + ')')
  foreach ($k in ($c.Switch.Modes.Keys | Sort-Object)) { Say ('switch: ' + (Get-CsInline $k 60) + ' ' + $c.Switch.Modes[$k]) }

  # age of a thing that has never happened = age of the database, so a new store does not alert at once
  $checks = @(
    @('local_snapshot', (Get-CsNewest (Get-CsBackupFiles (Get-CsSnapDir))), $script:CsAlertLocalMin, 'no local snapshot for {0} minutes: is "backup auto" still run every 30 minutes?'),
    @('offsite_backup', (Get-CsNewest (Get-CsBackupFiles (Get-CsOffsiteDir))), $script:CsAlertOffsiteMin, 'no offsite backup for {0} minutes')
  )
  foreach ($k in $checks) {
    if ($k[1]) { $age = [int]($now - $k[1].Time).TotalMinutes; Say ($k[0] + ': ' + $k[1].Name + ' age_minutes: ' + $age) }
    else { $age = [int]($now - $created).TotalMinutes; Say ($k[0] + ': none') }
    if ($age -gt $k[2]) { [void]$alerts.Add(($k[3] -f $age)) }
  }

  $v = $db.Query("SELECT at, verify_result FROM backups WHERE kind='verify' ORDER BY id DESC LIMIT 1", $null)
  if ($v.Length -gt 0) {
    Say ('restore_test: ' + (Get-CsInline $v[0][1] 200) + ' at ' + $v[0][0])
    if ($v[0][1] -ne 'PASS') { [void]$alerts.Add('the last restore test failed: ' + (Get-CsInline $v[0][1] 160)) }
    elseif (($now - (ConvertFrom-CsT $v[0][0])).TotalMinutes -gt $script:CsAlertVerifyMin) { [void]$alerts.Add('no restore test for more than 49 hours') }
  } else {
    Say 'restore_test: never'
    if (($now - $created).TotalMinutes -gt $script:CsAlertVerifyMin) { [void]$alerts.Add('no restore test has ever run') }
  }

  $imp = Get-CsMeta 'import_last_run'
  if ($imp) {
    Say ('import_last_run: ' + $imp + ' (' + (Get-CsInline (Get-CsMeta 'import_last_result') 120) + ')')
    $age = [int]($now - (ConvertFrom-CsT $imp)).TotalMinutes
  } else { Say 'import_last_run: never'; $age = [int]($now - $created).TotalMinutes }
  if ($age -gt $script:CsAlertImportMin) { [void]$alerts.Add("the importer has not run for $age minutes") }

  $dep = $db.Query('SELECT file, sha256, at FROM deployed ORDER BY file', $null)
  if ($dep.Length -eq 0) { Say 'deployed: never' }
  else {
    $target = Get-CsMeta 'deploy_target'; $bad = 0; $stale = 0
    foreach ($r in $dep) {
      $h = Get-CsFileHash (Join-Path $target $r[0])
      if ($h -ne $r[1]) { $bad++; [void]$alerts.Add('deployed file differs from what was deployed: ' + $r[0] + ' (' + $(if ($h -eq 'missing') { 'missing' } else { 'changed' }) + ')') }
      $srcHash = Get-CsFileHash (Join-Path $c.Root ('AUTO-REPLY\Store\' + $r[0]))
      if ($srcHash -ne 'missing' -and $srcHash -ne $r[1]) { $stale++ }
    }
    Say ('deployed: ' + $dep.Length + ' files at ' + $dep[0][2] + ' in ' + (Get-CsInline $target 200) + ' mismatches: ' + $bad)
    if ($stale -gt 0) { Say ("note: $stale source file(s) are newer than the deployed copy: run deploy when ready") }
  }

  # Per session: 'fallback' events (the session said it fell back to the files) and failed appends
  # (the store row exists but its file line does not).
  $since = Format-CsT $now.AddHours(-24)
  $fb = $db.Query("SELECT session, SUM(CASE WHEN summary LIKE 'file-append-failed%' THEN 0 ELSE 1 END), SUM(CASE WHEN summary LIKE 'file-append-failed%' THEN 1 ELSE 0 END) FROM events WHERE kind='fallback' AND at>=?1 GROUP BY session ORDER BY session", @($since))
  if ($fb.Length -eq 0) { Say 'fallbacks_24h: none' }
  foreach ($r in $fb) {
    Say ('fallbacks_24h: ' + $r[0] + ' fallback_events: ' + $r[1] + ' failed_appends: ' + $r[2])
    [void]$alerts.Add('session ' + $r[0] + ' fell back to the files ' + $r[1] + ' time(s) and had ' + $r[2] + ' failed append(s) in the last 24 hours')
  }

  foreach ($a in $alerts) { Say ('ALERT ' + $a) }
  if ($alerts.Count -gt 0) { $c.ExitCode = 1; $c.FirstLine = 'ERR alert ' + $alerts.Count + ' thing(s) need attention: see the ALERT lines' }
}

# ================================================================ report

function Invoke-CsReportApprovals {
  $c = $script:Cs; $db = $c.Db
  $rows = $db.Query("SELECT session, type, SUM(outcome='approved'), SUM(outcome='edited'), SUM(outcome='rejected'), SUM(outcome='no-answer'), SUM(outcome='shown') FROM approvals WHERE outcome<>'unparsed' GROUP BY session, type ORDER BY session, type", $null)
  Say ('rows: ' + $rows.Length)
  Say 'session | type | approved | edited | rejected | no-answer | shown | run'
  foreach ($r in $rows) {
    $run = Get-CsApprovalRun $r[0] $r[1]
    Say ($r[0] + ' | ' + (Get-CsInline $r[1] 40) + ' | ' + $r[2] + ' | ' + $r[3] + ' | ' + $r[4] + ' | ' + $r[5] + ' | ' + $r[6] + ' | ' + $run)
  }
  foreach ($r in $db.Query("SELECT session, COUNT(*), MAX(at) FROM approvals WHERE outcome='unparsed' GROUP BY session ORDER BY session", $null)) {
    Say ('note: ' + $r[0] + ' has ' + $r[1] + ' approvals.md line(s) the importer could not read (newest ' + $r[2] + '): runs are counted only after it')
  }
  Say 'The tool only counts. Whether a type may be sent automatically is decided by main (FLOW 4a).'
}

# For sessions in WRITE-BOTH: store rows whose file line is missing, and file lines the tool did not write.
function Invoke-CsReportDiff {
  $c = $script:Cs; $db = $c.Db
  $since = $c.Now.AddHours(-24); $sinceS = Format-CsT $since
  $missing = New-Object System.Collections.ArrayList; $foreign = New-Object System.Collections.ArrayList
  $sessions = 0
  foreach ($r in $c.Roster) {
    if (-not $r.active -or -not $r.folder) { continue }
    $mode = Get-CsMode $c.Switch $r.name
    if ($mode -ne 'WRITE-BOTH' -and $mode -ne 'STORE') { continue }
    $sessions++
    $rels = New-Object System.Collections.ArrayList
    foreach ($n in @('claims.md', 'auto-replies.md', 'approvals.md', 'follow-ups.md', 'important-questions.md')) { [void]$rels.Add($r.folder + '\' + $n) }
    if ($r.log_file -and $r.log_order -eq 'append') { [void]$rels.Add($r.folder + '\' + $r.log_file) }
    foreach ($rel in $rels) {
      $text = $null
      try { $text = Read-CsFile (Join-Path $c.Root $rel) } catch { [void]$missing.Add(@('- ' + $r.name + ' | ' + $rel + ' | could not be read')); continue }
      $inFile = @{}; $fileLines = @()
      if ($null -ne $text) { $fileLines = Get-CsLines $text }
      $hashes = New-Object string[] $fileLines.Length
      for ($i = 0; $i -lt $fileLines.Length; $i++) {
        if (-not $fileLines[$i].Trim()) { continue }
        $h = Get-CsHash $fileLines[$i]; $hashes[$i] = $h
        if ($inFile.ContainsKey($h)) { $inFile[$h]++ } else { $inFile[$h] = 1 }
      }
      # (a) lines the tool registered in the last 24 hours that are not in the file
      $need = @{}
      foreach ($t in $db.Query('SELECT hash, text, imported_at FROM import_raw WHERE parsed=2 AND file=?1 AND imported_at>=?2 ORDER BY id', @($rel, $sinceS))) {
        if ($need.ContainsKey($t[0])) { $need[$t[0]]++ } else { $need[$t[0]] = 1 }
        $have = 0; if ($inFile.ContainsKey($t[0])) { $have = $inFile[$t[0]] }
        if ($have -lt $need[$t[0]]) { [void]$missing.Add(@(('- ' + $r.name + ' | ' + $rel + ' | written to the store at ' + $t[2])) + (New-CsQuote 'line' $t[1])) }
      }
      # (b) dated lines of the last 24 hours that the tool never registered: the session fell back, or wrote by hand
      $tool = New-Object 'System.Collections.Generic.HashSet[string]'
      foreach ($t in $db.Query('SELECT DISTINCT hash FROM import_raw WHERE parsed=2 AND file=?1', @($rel))) { [void]$tool.Add($t[0]) }
      for ($i = 0; $i -lt $fileLines.Length; $i++) {
        if (-not $hashes[$i] -or $tool.Contains($hashes[$i])) { continue }
        $m = [regex]::Match($fileLines[$i], '^\s*(?:-\s+)?(?:\*\*)?(\d{4}-\d{2}-\d{2})(?: (\d{2}:\d{2}))?')
        if (-not $m.Success) { continue }
        $when = $m.Groups[1].Value + ' 23:59'; if ($m.Groups[2].Success) { $when = $m.Groups[1].Value + ' ' + $m.Groups[2].Value }
        $d = ConvertFrom-CsT $when
        if ($null -eq $d -or $d -lt $since -or $d -gt $c.Now.AddDays(1)) { continue }
        [void]$foreign.Add(@(('- ' + $r.name + ' | ' + $rel + ' | line ' + ($i + 1))) + (New-CsQuote 'line' $fileLines[$i]))
      }
    }
  }
  Say-KV 'sessions_in_write_both' $sessions
  Say-List 'missing_in_file' $missing
  Say-List 'not_written_by_tool' $foreign
  Say-KV 'differences' ($missing.Count + $foreign.Count)
}

# ================================================================ export (generated views)

# Returns the number of view files whose content changed. Views are the tool's own files, so they are
# replaced whole; a file is rewritten only when its content differs, to keep OneDrive quiet.
function Export-CsViews {
  $c = $script:Cs; $db = $c.Db
  $dir = Join-Path $c.Root 'AUTO-REPLY\Store\views'
  $changed = 0
  $dot = $script:CsDot
  foreach ($r in $c.Roster) {
    if (-not $r.active) { continue }
    $s = $r.name
    $views = [ordered]@{}
    $b = New-Object System.Collections.ArrayList
    foreach ($x in $db.Query("SELECT platform, customer, step, due_at FROM followups WHERE session=?1 AND status='active' ORDER BY due_at, id", @($s))) { [void]$b.Add('- ' + $x[0] + $dot + (ConvertTo-CsSafe $x[1]) + $dot + 'step ' + $x[2] + ' of 5 due ' + $x[3]) }
    $views['follow-ups.md'] = @('active follow-up sequences', $b)
    $b = New-Object System.Collections.ArrayList
    foreach ($x in $db.Query('SELECT at, platform, customer, kind, text, why FROM replies WHERE session=?1 ORDER BY at DESC, id DESC LIMIT 200', @($s))) { [void]$b.Add('- ' + $x[0] + $dot + $x[1] + $dot + (ConvertTo-CsSafe $x[2]) + $dot + $x[3] + $dot + 'sent: "' + (ConvertTo-CsSafe $x[4]) + '"' + $dot + 'why: ' + (ConvertTo-CsSafe $x[5])) }
    $views['replies.md'] = @('replies sent (newest first, last 200)', $b)
    $b = New-Object System.Collections.ArrayList
    foreach ($x in $db.Query('SELECT created_at, platform, customer, until_at, released_at FROM claims WHERE session=?1 ORDER BY created_at DESC, id DESC LIMIT 200', @($s))) { $tail = 'until ' + $x[3]; if ($x[4]) { $tail = 'released ' + $x[4] }; [void]$b.Add('- ' + $x[0] + $dot + $x[1] + $dot + (ConvertTo-CsSafe $x[2]) + $dot + $tail) }
    $views['claims.md'] = @('claims (newest first, last 200)', $b)
    $b = New-Object System.Collections.ArrayList
    foreach ($x in $db.Query("SELECT at, customer, platform, type, outcome, note FROM approvals WHERE session=?1 AND outcome<>'unparsed' ORDER BY at DESC, id DESC LIMIT 300", @($s))) { [void]$b.Add('- ' + $x[0] + ' | ' + (ConvertTo-CsSafe $x[1]) + ' | ' + $x[2] + ' | ' + (ConvertTo-CsSafe $x[3]) + ' | ' + $x[4] + ' | ' + (ConvertTo-CsSafe $x[5])) }
    $views['approvals.md'] = @('approval log (newest first, last 300)', $b)
    $b = New-Object System.Collections.ArrayList
    foreach ($x in $db.Query('SELECT at, kind, customer, text, handled_at FROM assignments WHERE to_session=?1 ORDER BY at DESC, id DESC LIMIT 200', @($s))) { $st = 'open'; if ($x[4]) { $st = 'handled ' + $x[4] }; [void]$b.Add('- ' + $x[0] + $dot + (ConvertTo-CsSafe $x[1]) + $dot + (ConvertTo-CsSafe $x[2]) + $dot + (ConvertTo-CsSafe $x[3]) + $dot + $st) }
    $views['assignments.md'] = @('assignments for this session (newest first, last 200)', $b)
    $b = New-Object System.Collections.ArrayList
    foreach ($x in $db.Query("SELECT at, kind, summary FROM events WHERE session=?1 AND kind NOT IN ('check-start') AND at>=?2 ORDER BY at DESC, id DESC LIMIT 1000", @($s, ($c.Now.ToString('yyyy-MM', $script:CsInv) + '-01 00:00:00')))) { [void]$b.Add('- ' + $x[0] + $dot + $x[1] + $dot + (ConvertTo-CsSafe $x[2])) }
    $views['log.md'] = @('log, this month (newest first)', $b)
    $b = New-Object System.Collections.ArrayList
    foreach ($x in $db.Query('SELECT at, platform, customer, question, status, q_number FROM questions WHERE session=?1 ORDER BY at DESC, id DESC LIMIT 300', @($s))) { [void]$b.Add('- ' + $x[0] + $dot + $x[1] + $dot + (ConvertTo-CsSafe $x[2]) + $dot + '"' + (ConvertTo-CsSafe $x[3]) + '"' + $dot + $x[4] + $(if ($x[5]) { ' ' + (ConvertTo-CsSafe $x[5]) } else { '' })) }
    $views['questions.md'] = @('questions', $b)

    $folder = Join-Path $dir ([regex]::Replace($s, '[\\/:*?"<>|]', '_'))
    foreach ($name in $views.Keys) {
      $sb = New-Object System.Text.StringBuilder
      [void]$sb.Append('# ' + $s + ': ' + $views[$name][0] + "`n`n")
      [void]$sb.Append("Generated by the CS store (cs.ps1 export). Do not edit: this file is overwritten.`n`n")
      if ($views[$name][1].Count -eq 0) { [void]$sb.Append("(none)`n") }
      foreach ($l in $views[$name][1]) { [void]$sb.Append($l).Append("`n") }
      $bytes = $script:CsUtf8.GetBytes($sb.ToString())
      $path = Join-Path $folder $name
      $same = $false
      if ([IO.File]::Exists($path)) {
        $old = Read-CsBytes $path
        if ($old.Length -eq $bytes.Length -and ([Convert]::ToBase64String($old) -ceq [Convert]::ToBase64String($bytes))) { $same = $true }
      }
      if (-not $same) { Write-CsOwnFile $path $bytes; $changed++ }
    }
  }
  Set-CsMeta 'export_last' $c.NowS
  return $changed
}

function Invoke-CsExport {
  $n = Export-CsViews
  Say-KV 'files_changed' $n
  Say-KV 'views' 'AUTO-REPLY\Store\views\<session>\'
}

# ================================================================ deploy / roster

# Copies the tool to the folder sessions call it from and records each file's SHA-256, so health can
# tell when the deployed copy is not what was deployed.
function Invoke-CsDeploy {
  $c = $script:Cs; $db = $c.Db
  $src = $c.Source; if (-not $src) { $src = Join-Path $c.Root 'AUTO-REPLY\Store' }
  $dst = $c.Target; if (-not $dst) { $dst = $script:CsDefaultTarget }
  $src = [IO.Path]::GetFullPath($src).TrimEnd('\'); $dst = [IO.Path]::GetFullPath($dst).TrimEnd('\')
  if ($src -ieq $dst) { Fail 'bad-target' 'the target is the source folder' }
  if (-not [IO.File]::Exists((Join-Path $src 'cs.ps1'))) { Fail 'bad-source' 'cs.ps1 not found in the source folder' }
  $files = New-Object System.Collections.ArrayList
  [void]$files.Add('cs.ps1'); [void]$files.Add('schema.sql')
  foreach ($p in ([IO.Directory]::GetFiles((Join-Path $src 'lib')) | Sort-Object)) {
    $ext = [IO.Path]::GetExtension($p).ToLowerInvariant()
    if ($ext -eq '.ps1' -or $ext -eq '.cs') { [void]$files.Add('lib\' + [IO.Path]::GetFileName($p)) }
  }
  foreach ($f in $files) { if (-not [IO.File]::Exists((Join-Path $src $f))) { Fail 'bad-source' "missing in the source folder: $f" } }
  if (-not [IO.Directory]::Exists($dst)) {
    # The tool makes the last folder only. Its parent (C:CSStore on the live PC) is created by hand at stage 1.
    if (-not [IO.Directory]::Exists([IO.Path]::GetDirectoryName($dst))) { Fail 'target-missing' 'the parent folder of the target does not exist (the tool does not create it)' }
    [void][IO.Directory]::CreateDirectory($dst)
  }
  $rows = New-Object System.Collections.ArrayList
  foreach ($f in $files) {
    $bytes = Read-CsBytes (Join-Path $src $f)
    Write-CsOwnFile (Join-Path $dst $f) $bytes
    $want = [BitConverter]::ToString($script:CsSha.ComputeHash($bytes)).Replace('-', '').ToLowerInvariant()
    $got = Get-CsFileHash (Join-Path $dst $f)
    if ($got -ne $want) { Fail 'deploy-failed' "the copy of $f does not match its source: run deploy again" }
    [void]$rows.Add(@($f, $want))
  }
  $db.Begin()
  try {
    [void]$db.Exec('DELETE FROM deployed', $null)
    foreach ($r in $rows) { [void]$db.Exec('INSERT INTO deployed(file, sha256, at) VALUES(?1, ?2, ?3)', @($r[0], $r[1], $c.NowS)) }
    Set-CsMeta 'deploy_target' $dst
    Set-CsMeta 'deploy_source' $src
    $db.Commit()
  } catch { $db.Rollback(); throw }
  Say-KV 'files' $rows.Count
  Say-KV 'target' $dst
  foreach ($r in $rows) { Say ('- ' + $r[0] + ' ' + $r[1].Substring(0, 12)) }
}

function Invoke-CsRosterSync {
  $c = $script:Cs; $db = $c.Db
  $list = Read-CsRosterJson
  $db.Begin()
  try {
    [void]$db.Exec('DELETE FROM roster', $null)
    foreach ($r in $list) {
      [void]$db.Exec('INSERT INTO roster(name, kind, staff, brand, folder, session_id, log_file, log_order, cover, active) VALUES(?1, ?2, ?3, ?4, ?5, ?6, ?7, ?8, ?9, ?10)',
        @($r.name, $r.kind, $r.staff, $r.brand, $r.folder, $r.session_id, $r.log_file, $r.log_order, $r.cover, [bool]$r.active))
    }
    $db.Commit()
  } catch { $db.Rollback(); throw }
  Say-KV 'sessions' $list.Count
  foreach ($r in $list) { $a = 'active'; if (-not $r.active) { $a = 'inactive' }; Say ('- ' + $r.name + ' (' + (Get-CsInline $r.kind 30) + ', ' + $a + ')') }
}
