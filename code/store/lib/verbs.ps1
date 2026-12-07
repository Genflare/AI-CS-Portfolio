# CS store: the session verbs (SPEC.md 1.1, section 5). One function per verb.
# Shape of every write verb: validate the input, read any old files, then ONE transaction for the store
# rows and the registration of the file lines; the appends themselves happen after the commit (dispatcher).

function Add-CsEvent([string]$Kind, $Summary, $Site, $New, $Sent, $Flagged) {
  $c = $script:Cs
  [void]$c.Db.Exec("INSERT INTO events(at, at_utc, session, kind, summary, site, n_new, n_sent, n_flagged, source) VALUES(?1, ?2, ?3, ?4, ?5, ?6, ?7, ?8, ?9, 'tool')",
    @($c.NowS, $c.NowUtc, $c.Me, $Kind, $Summary, $Site, $New, $Sent, $Flagged))
  return $c.Db.LastId()
}

# true when the file's hash differs from the one this session saw at its last check-start
function Update-CsSeen([string]$File, [string]$Hash) {
  $c = $script:Cs
  $prev = $c.Db.Scalar('SELECT hash FROM file_seen WHERE session=?1 AND file=?2', @($c.Me, $File))
  if ($prev -ceq $Hash) { return $false }
  [void]$c.Db.Exec('INSERT OR REPLACE INTO file_seen(session, file, hash, seen_at) VALUES(?1, ?2, ?3, ?4)', @($c.Me, $File, $Hash, $c.NowS))
  return $true
}

# The parts of STATUS.md a session must see at every check, printed as found (SPEC 5, check-start).
function Get-CsStatusLines($Text) {
  $out = New-Object System.Collections.ArrayList
  if ($null -eq $Text) { [void]$out.Add('(STATUS.md could not be read: read it yourself before any automatic send)'); return ,$out }
  $lines = Get-CsLines $Text
  foreach ($start in @('**Global:', '**Conversation mode:')) {
    $hit = $null
    foreach ($l in $lines) { if ($l.TrimStart().StartsWith($start)) { $hit = $l.Trim(); break } }
    if ($hit) { [void]$out.Add($hit) } else { [void]$out.Add("(no line starting $start was found: read STATUS.md yourself)") }
  }
  $inTable = $false; $rows = 0
  foreach ($l in $lines) {
    $t = $l.Trim()
    if (-not $inTable) { if ($t -match '^\|\s*Project\s*\|\s*Status\s*\|') { $inTable = $true } else { continue } }
    if (-not $t.StartsWith('|')) { break }
    if ($t -match '^\|[\s:\-|]+$') { continue }
    $cells = $t.Split('|')
    if ($cells.Length -ge 3) { [void]$out.Add('| ' + $cells[1].Trim() + ' | ' + $cells[2].Trim() + ' |'); $rows++ }
  }
  if ($rows -eq 0) { [void]$out.Add('(no | Project | Status | table was found: read STATUS.md yourself)') }
  $inHol = $false; $n = 0
  foreach ($l in $lines) {
    if (-not $inHol) { if ($l.Contains('**Public holidays**')) { $inHol = $true; [void]$out.Add($l.TrimEnd()) }; continue }
    if ($l.TrimStart().StartsWith('#')) { break }
    if (-not $l.Trim()) { continue }
    $n++; if ($n -gt 40) { [void]$out.Add('(more holiday lines: read STATUS.md)'); break }
    [void]$out.Add($l.TrimEnd())
  }
  if (-not $inHol) { [void]$out.Add('(no **Public holidays** line was found: read STATUS.md yourself)') }
  return ,$out
}

function Invoke-CsCheckStart {
  $c = $script:Cs; $db = $c.Db; $me = $c.Me; $row = $c.MeRow

  # --- old files first, before any database lock is held
  $statusText = $null
  try { $statusText = Read-CsFile (Join-Path $c.Root 'AUTO-REPLY\STATUS.md') } catch { $statusText = $null }
  $statusHash = 'missing'; if ($null -ne $statusText) { $statusHash = Get-CsHash $statusText }
  $rules = New-Object System.Collections.ArrayList
  foreach ($n in @('FLOW.md', 'HOUSE-RULES.md', 'VOICE.md')) { [void]$rules.Add(@{ Name = $n; Rel = ('AUTO-REPLY\' + $n) }) }
  if ($row.folder) {
    $mine = $row.folder + '\CLAUDE.md'
    $brand = ($row.folder.Split('\')[0]) + '\CLAUDE.md'
    [void]$rules.Add(@{ Name = 'my CLAUDE.md'; Rel = $mine })
    if ($brand -ine $mine) { [void]$rules.Add(@{ Name = 'brand CLAUDE.md'; Rel = $brand }) }
  }
  foreach ($f in $rules) { $f.Hash = Get-CsFileHash (Join-Path $c.Root $f.Rel) }
  $reportLock = Get-CsLockFileLine $script:CsReportLockRel
  $skincareLock = Get-CsLockFileLine $script:CsSkincareLockRel
  $fileClaims = Get-CsClaimFileLines 10
  # assignments.md is still written by hand (newest first), so the store copy is refreshed here
  try { $null = Import-CsOneFile 'WhatsApp check' $script:CsAssignRel 'assignments' $true }
  catch { Say 'warn: assignments.md could not be mirrored: read the file yourself this check' }

  $changed = New-Object System.Collections.ArrayList
  $now = $c.Now
  $db.Begin()
  try {
    $statusChanged = Update-CsSeen 'AUTO-REPLY\STATUS.md' $statusHash
    foreach ($f in $rules) { if (Update-CsSeen $f.Rel $f.Hash) { [void]$changed.Add($f.Name) } }
    $lastEnd = $db.Scalar("SELECT at FROM events WHERE session=?1 AND kind='check-end' AND source='tool' ORDER BY id DESC LIMIT 1", @($me))
    $null = Add-CsEvent 'check-start' $null $null $null $null $null

    $storeLocks = $db.Query('SELECT name, session, until_at FROM locks WHERE until_at>?1 ORDER BY name', @($c.NowS))
    $asgTotal = [int]$db.Scalar('SELECT COUNT(*) FROM assignments WHERE to_session=?1 AND handled_at IS NULL', @($me))
    $asg = $db.Query('SELECT id, at, kind, platform, customer, text FROM assignments WHERE to_session=?1 AND handled_at IS NULL ORDER BY at DESC, id DESC LIMIT 20', @($me))
    $dueTotal = [int]$db.Scalar("SELECT COUNT(*) FROM followups WHERE session=?1 AND status='active' AND due_at<=?2", @($me, $c.NowS))
    $due = $db.Query("SELECT id, platform, customer, step, due_at FROM followups WHERE session=?1 AND status='active' AND due_at<=?2 ORDER BY due_at, id LIMIT 20", @($me, $c.NowS))
    $recent = $db.Query('SELECT created_at, platform, customer, session FROM claims WHERE session<>?1 AND created_at>=?2 AND released_at IS NULL ORDER BY created_at, id', @($me, (Format-CsT $now.AddMinutes(-10))))
    $waiting = $db.Query("SELECT s.id, s.at, s.platform, s.customer, s.type FROM approvals s WHERE s.session=?1 AND s.outcome='shown' AND NOT EXISTS (SELECT 1 FROM approvals x WHERE x.session=s.session AND x.key=s.key AND x.type=s.type AND x.outcome NOT IN ('shown','unparsed') AND x.id>s.id) ORDER BY s.id DESC", @($me))
    $crons = $db.Query('SELECT cron_id, purpose, expires_at FROM crons WHERE session=?1 AND expires_at IS NOT NULL AND expires_at<=?2 ORDER BY expires_at', @($me, (Format-CsT $now.AddDays(5))))
    $fallbacks = [int]$db.Scalar("SELECT COUNT(*) FROM events WHERE session=?1 AND kind='fallback' AND at>=?2", @($me, (Format-CsT $now.AddHours(-24))))
    $db.Commit()
  } catch { $db.Rollback(); throw }

  # --- output, in the order of the SPEC
  Say-KV 'now' $c.NowS
  Say-KV 'weekday' $now.DayOfWeek.ToString()
  $office = 'no'
  if ($now.DayOfWeek -ne [DayOfWeek]::Saturday -and $now.DayOfWeek -ne [DayOfWeek]::Sunday -and $now.Hour -ge 9 -and $now.Hour -lt 17) { $office = 'yes' }
  Say-KV 'office_hours_by_clock' $office
  Say 'switch:'
  foreach ($l in (Get-CsStatusLines $statusText)) { Say ('  ' + [regex]::Replace($l, '[\u0000-\u0008\u000A-\u001F\u007F]', ' ')) }
  $yn = 'no'; if ($statusChanged) { $yn = 'yes' }
  Say ('STATUS.md changed since my last check: ' + $yn)
  if ($changed.Count -eq 0) { Say 'rules_changed: none' } else { Say ('rules_changed: ' + ($changed -join ', ')) }
  if ($null -eq $reportLock) { Say 'report_lock: (no file)' } else { Say-KV 'report_lock' $reportLock }

  $lockRows = New-Object System.Collections.ArrayList
  if (Get-CsLockedUntil $skincareLock) { [void]$lockRows.Add(@('- file: Skincare browser-lock.md says: ' + (Get-CsInline $skincareLock))) }
  foreach ($r in $storeLocks) { [void]$lockRows.Add(@('- name: ' + (Get-CsInline $r[0] 60) + ' held_by: ' + $r[1] + ' until: ' + $r[2])) }
  Say-List 'locks' $lockRows

  if ($lastEnd) {
    $mins = [int][Math]::Floor(($now - (ConvertFrom-CsT $lastEnd)).TotalMinutes)
    Say-KV 'last_check_end' $lastEnd
    Say-KV 'minutes_since' $mins
    $cu = 'no'; if ($mins -gt 45) { $cu = 'yes' }
    Say-KV 'catch_up' $cu
  } else {
    Say 'last_check_end: never'
    Say 'catch_up: yes'
  }

  $rows = New-Object System.Collections.ArrayList
  foreach ($r in $asg) {
    $lines = New-Object System.Collections.ArrayList
    $head = '- id: ' + $r[0] + ' at: ' + $r[1] + ' kind: ' + (Get-CsInline $r[2] 80)
    if ($r[3]) { $head += ' platform: ' + (Get-CsInline $r[3] 40) }
    [void]$lines.Add($head)
    if ($r[4]) { foreach ($l in (New-CsQuote 'customer' $r[4])) { [void]$lines.Add($l) } }
    foreach ($l in (New-CsQuote 'text' $r[5])) { [void]$lines.Add($l) }
    [void]$rows.Add($lines.ToArray())
  }
  Say-List 'assignments' $rows $asgTotal

  $rows = New-Object System.Collections.ArrayList
  foreach ($r in $due) { [void]$rows.Add(@(('- id: ' + $r[0] + ' platform: ' + $r[1] + ' step: ' + $r[3] + ' of 5 due: ' + $r[4])) + (New-CsQuote 'customer' $r[2])) }
  Say-List 'followups_due' $rows $dueTotal

  # Other sessions' claims of the last 10 minutes: store rows and file tails, each once, as quoted lines.
  $rows = New-Object System.Collections.ArrayList; $seen = @{}
  foreach ($r in $recent) {
    $line = (Format-CsMin (ConvertFrom-CsT $r[0])) + $script:CsDot + $r[1] + $script:CsDot + (ConvertTo-CsSafe $r[2]) + $script:CsDot + $r[3]
    if (-not $seen.ContainsKey($line)) { $seen[$line] = $true; [void]$rows.Add((New-CsQuote '' $line)) }
  }
  foreach ($l in $fileClaims) { if (-not $seen.ContainsKey($l.Line)) { $seen[$l.Line] = $true; [void]$rows.Add((New-CsQuote '' $l.Line)) } }
  Say-List 'claims_recent' $rows

  $rows = New-Object System.Collections.ArrayList
  foreach ($r in $waiting) { [void]$rows.Add(@(('- id: ' + $r[0] + ' at: ' + $r[1] + ' platform: ' + $r[2] + ' type: ' + (Get-CsInline $r[4] 40))) + (New-CsQuote 'customer' $r[3])) }
  Say-List 'approvals_waiting' $rows

  $rows = New-Object System.Collections.ArrayList
  foreach ($r in $crons) { [void]$rows.Add(@('- cron_id: ' + (Get-CsInline $r[0] 64) + ' purpose: ' + (Get-CsInline $r[1] 60) + ' expires: ' + $r[2])) }
  Say-List 'crons_expiring' $rows

  if ($fallbacks -gt 0) { Say ("store_notes: $fallbacks fallback events in the last 24 hours") }
}

# ---------------------------------------------------------------- claim / release

function Invoke-CsClaim {
  $c = $script:Cs; $db = $c.Db; $d = $c.In
  $k = Get-InCustomer $d
  $purpose = Get-InStr $d 'purpose' -Max 100; if (-not $purpose) { $purpose = 'auto-reply' }
  $minutes = Get-InInt $d 'minutes' 10 1 60

  # Steps 1 and 2: the files win. A matching recent line in ANY other session's claims.md is a LOST,
  # whatever that session's mode (it may have fallen back to the files).
  $custKey = Get-CsCustKey $k.Customer
  $others = New-Object System.Collections.ArrayList
  foreach ($l in (Get-CsClaimFileLines $minutes)) {
    if ($l.CustKey -and $l.Platform -and $l.CustKey -ceq $custKey -and $l.Platform -ceq $k.Platform) {
      Say ('result: LOST held_by: ' + $l.Session + ' seen_in: file')
      Say-Quote 'line' $l.Line
      return
    }
    [void]$others.Add($l)
  }

  # Step 3: one statement decides. Renewing my own live claim: the old row is closed and a new one made,
  # so each claim line in the file has exactly one store row.
  $until = Format-CsT $c.Now.AddMinutes($minutes)
  $won = $false; $holder = $null; $id = $null
  $db.Begin()
  try {
    [void]$db.Exec('UPDATE claims SET released_at=?1 WHERE key=?2 AND session=?3 AND released_at IS NULL AND until_at>?1', @($c.NowS, $k.Key, $c.Me))
    $n = $db.Exec("INSERT INTO claims(key, platform, customer, shop, session, purpose, created_at, created_utc, until_at, source) SELECT ?1, ?2, ?3, ?4, ?5, ?6, ?7, ?8, ?9, 'tool' WHERE NOT EXISTS (SELECT 1 FROM claims WHERE key=?1 AND session<>?5 AND released_at IS NULL AND until_at>?7)",
      @($k.Key, $k.Platform, $k.Customer, $k.Shop, $c.Me, $purpose, $c.NowS, $c.NowUtc, $until))
    if ($n -eq 1) {
      $won = $true; $id = $db.LastId()
      $rel = Get-CsMyFileRel 'claims.md'
      if ($rel) { Add-CsFileLine $rel ($c.NowMin + $script:CsDot + $k.Platform + $script:CsDot + (ConvertTo-CsSafe $k.Customer) + $script:CsDot + (ConvertTo-CsSafe $c.Me)) 'claims' $id }
    } else {
      $holder = $db.Query('SELECT session, until_at FROM claims WHERE key=?1 AND session<>?2 AND released_at IS NULL AND until_at>?3 ORDER BY until_at DESC LIMIT 1', @($k.Key, $c.Me, $c.NowS))
    }
    $db.Commit()
  } catch { $db.Rollback(); throw }

  if (-not $won) {
    if ($holder.Length -gt 0) { Say ('result: LOST held_by: ' + $holder[0][0] + ' until ' + $holder[0][1]) } else { Say 'result: LOST held_by: unknown' }
    return
  }
  Say ('result: WON until ' + $until)
  Say-KV 'claim_id' $id
  if ($others.Count -gt 0) {
    # Step 4: lines a model wrote by hand may name the same person differently; the session judges.
    Say 'check_these:'
    $n = [Math]::Min($others.Count, $script:CsListCap)
    for ($i = 0; $i -lt $n; $i++) { Say-Quote '' $others[$i].Line }
    if ($others.Count -gt $n) { Say ('+' + ($others.Count - $n) + ' more') }
    Say 'If any of these is this same customer, run release and back off.'
  }
}

function Invoke-CsRelease {
  $c = $script:Cs; $db = $c.Db
  $k = Get-InCustomer $c.In
  $released = $false
  $db.Begin()
  try {
    $id = $db.Scalar('SELECT id FROM claims WHERE key=?1 AND session=?2 AND released_at IS NULL AND until_at>?3 ORDER BY id DESC LIMIT 1', @($k.Key, $c.Me, $c.NowS))
    if ($id) {
      [void]$db.Exec('UPDATE claims SET released_at=?1 WHERE key=?2 AND session=?3 AND released_at IS NULL AND until_at>?1', @($c.NowS, $k.Key, $c.Me))
      $rel = Get-CsMyFileRel 'claims.md'
      if ($rel) { Add-CsFileLine $rel ($c.NowMin + $script:CsDot + $k.Platform + $script:CsDot + (ConvertTo-CsSafe $k.Customer) + $script:CsDot + 'released by ' + (ConvertTo-CsSafe $c.Me)) 'claims' ([long]$id) }
      $released = $true
    }
    $db.Commit()
  } catch { $db.Rollback(); throw }
  if ($released) { Say 'result: RELEASED' } else { Say 'result: NONE (no live claim of mine on that customer)' }
}

# ---------------------------------------------------------------- lock

function Invoke-CsLockStatus {
  $c = $script:Cs
  $rows = New-Object System.Collections.ArrayList
  foreach ($r in $c.Db.Query('SELECT name, session, until_at FROM locks WHERE until_at>?1 ORDER BY name', @($c.NowS))) {
    [void]$rows.Add(@('- name: ' + (Get-CsInline $r[0] 60) + ' held_by: ' + $r[1] + ' until: ' + $r[2]))
  }
  Say-List 'store_locks' $rows
  foreach ($f in @(@('tsl_browser_lock', $script:CsSkincareLockRel), @('report_lock', $script:CsReportLockRel))) {
    $line = Get-CsLockFileLine $f[1]
    if ($null -eq $line) { Say ($f[0] + ': (no file)'); continue }
    Say-KV $f[0] $line
    $live = 'no'; if (Get-CsLockedUntil $line) { $live = 'yes' }
    Say ($f[0] + '_locked_now: ' + $live)
  }
}

# Reserved for stage 4: the dispatcher answers ERR not-yet unless the session's mode is STORE.
function Invoke-CsLockAcquire {
  $c = $script:Cs; $db = $c.Db; $d = $c.In
  $name = (Get-InStr $d 'name' -Required -Max 100).Trim().ToLowerInvariant()
  $minutes = Get-InInt $d 'minutes' 4 1 10
  # The lock files stay in force until every session has moved, so they are honoured here too.
  foreach ($f in @(@('Skincare browser-lock.md', $script:CsSkincareLockRel), @('Weekly report report-lock.md', $script:CsReportLockRel))) {
    $line = Get-CsLockFileLine $f[1]
    $u = Get-CsLockedUntil $line
    if ($u -and ($line -notmatch ('\bby\s+' + [regex]::Escape($c.Me) + '\s*$'))) {
      Say ('result: BUSY held_by: ' + $f[0] + ' until ' + (Format-CsT $u))
      return
    }
  }
  $until = Format-CsT $c.Now.AddMinutes($minutes)
  $db.Begin()
  try {
    # One statement: take the lock when it is free, expired, or already mine.
    $n = $db.Exec('INSERT INTO locks(name, session, until_at, taken_at) VALUES(?1, ?2, ?3, ?4) ON CONFLICT(name) DO UPDATE SET session=excluded.session, until_at=excluded.until_at, taken_at=excluded.taken_at WHERE locks.until_at<=?4 OR locks.session=excluded.session',
      @($name, $c.Me, $until, $c.NowS))
    $holder = $db.Query('SELECT session, until_at FROM locks WHERE name=?1', @($name))
    $db.Commit()
  } catch { $db.Rollback(); throw }
  if ($n -ge 1 -and $holder.Length -gt 0 -and $holder[0][0] -ceq $c.Me) { Say ('result: WON until ' + $until) }
  else { Say ('result: BUSY held_by: ' + $holder[0][0] + ' until ' + $holder[0][1]) }
}

function Invoke-CsLockRelease {
  $c = $script:Cs
  $name = (Get-InStr $c.In 'name' -Required -Max 100).Trim().ToLowerInvariant()
  $n = $c.Db.Exec('DELETE FROM locks WHERE name=?1 AND session=?2', @($name, $c.Me))
  if ($n -ge 1) { Say 'result: RELEASED' } else { Say 'result: NONE (that lock is not mine)' }
}

# ---------------------------------------------------------------- reply-log / followup

function Get-CsFollowupLine([string]$Platform, $Customer, [string]$Tail) {
  return ($script:Cs.NowMin + $script:CsDot + $Platform + $script:CsDot + (ConvertTo-CsSafe $Customer) + $script:CsDot + $Tail)
}

function Invoke-CsReplyLog {
  $c = $script:Cs; $db = $c.Db; $d = $c.In
  $k = Get-InCustomer $d
  $kind = Get-InEnum $d 'kind' @('automatic', 'holding', 'template', 'approved', 'other')
  $text = Get-InStr $d 'text' -Required
  $auto = @('automatic', 'holding', 'template') -contains $kind
  $why = Get-InStr $d 'why' -Max 4000
  # A message sent without staff approving it must say which rule or answer allowed it.
  if ($auto -and (-not $why -or -not $why.Trim())) { Fail 'missing-field' 'why' }
  $lever = Get-InStr $d 'lever' -Max 100
  $unread = Get-InBool $d 'unread' $false
  $follow = Get-InBool $d 'followup' $true

  $followId = $null; $due = $null
  $custSafe = ConvertTo-CsSafe $k.Customer
  $db.Begin()
  try {
    [void]$db.Exec("INSERT INTO replies(at, at_utc, session, platform, customer, shop, key, kind, text, why, lever, unread, source) VALUES(?1, ?2, ?3, ?4, ?5, ?6, ?7, ?8, ?9, ?10, ?11, ?12, 'tool')",
      @($c.NowS, $c.NowUtc, $c.Me, $k.Platform, $k.Customer, $k.Shop, $k.Key, $kind, $text, $why, $lever, $unread))
    $replyId = $db.LastId()
    if ($follow) {
      # A new reply restarts the 1-2-5-15-30 sequence for that customer.
      [void]$db.Exec("UPDATE followups SET status='closed', closed_at=?1, result='superseded' WHERE session=?2 AND key=?3 AND status='active'", @($c.NowS, $c.Me, $k.Key))
      $dueT = $c.Now.AddMinutes($script:CsWaits[0]); $due = Format-CsT $dueT
      [void]$db.Exec("INSERT INTO followups(session, key, platform, customer, reply_id, step, due_at, status, created_at, source) VALUES(?1, ?2, ?3, ?4, ?5, 1, ?6, 'active', ?7, 'tool')",
        @($c.Me, $k.Key, $k.Platform, $k.Customer, $replyId, $due, $c.NowS))
      $followId = $db.LastId()
    }
    if ($auto) {
      $rel = Get-CsMyFileRel 'auto-replies.md'
      if ($rel) {
        $line = $c.NowMin + $script:CsDot + $k.Platform + $script:CsDot + $custSafe + $script:CsDot + 'sent: "' + (ConvertTo-CsSafe $text) + '"' + $script:CsDot + 'why: ' + (ConvertTo-CsSafe $why)
        if ($lever -and $lever.Trim()) { $line += ' [LEVER:' + (ConvertTo-CsSafe $lever.Trim()) + ']' }
        if ($unread) { $line += ' ' + $script:CsArrow + ' unread' }
        Add-CsFileLine $rel $line 'replies' $replyId
      }
    }
    # The weekly report counts "AUTO-SENT" and "SENT ... approved" in the run logs: those words are fixed.
    $log = Get-CsMyLogRel
    if ($log -and $auto) { Add-CsFileLine $log ('- ' + $c.NowMin + $script:CsDot + 'AUTO-SENT' + $script:CsDot + $k.Platform + $script:CsDot + $custSafe + $script:CsDot + (ConvertTo-CsSafe $why)) 'replies' $replyId }
    if ($log -and $kind -eq 'approved') { Add-CsFileLine $log ('- ' + $c.NowMin + $script:CsDot + 'SENT (approved by staff)' + $script:CsDot + $k.Platform + $script:CsDot + $custSafe) 'replies' $replyId }
    if ($follow) {
      $rel = Get-CsMyFileRel 'follow-ups.md'
      if ($rel) { Add-CsFileLine $rel (Get-CsFollowupLine $k.Platform $k.Customer ('follow-up step 1 of 5 due ' + $dueT.ToString('HH:mm', $script:CsInv))) 'followups' $followId }
    }
    $db.Commit()
  } catch { $db.Rollback(); throw }
  Say-KV 'reply_id' $replyId
  if ($follow) { Say-KV 'followup_id' $followId; Say-KV 'next_due' $due } else { Say 'followup_id: none'; Say 'next_due: none' }
}

function Say-CsFollowups([string]$Title, [bool]$DueOnly) {
  $c = $script:Cs
  $where = "session=?1 AND status='active'"; $p = @($c.Me)
  if ($DueOnly) { $where += ' AND due_at<=?2'; $p = @($c.Me, $c.NowS) }
  $total = [int]$c.Db.Scalar("SELECT COUNT(*) FROM followups WHERE $where", $p)
  $rows = New-Object System.Collections.ArrayList
  foreach ($r in $c.Db.Query("SELECT id, platform, customer, step, due_at FROM followups WHERE $where ORDER BY due_at, id LIMIT 20", $p)) {
    [void]$rows.Add(@(('- id: ' + $r[0] + ' platform: ' + $r[1] + ' step: ' + $r[3] + ' of 5 due: ' + $r[4])) + (New-CsQuote 'customer' $r[2]))
  }
  Say-List $Title $rows $total
}

function Invoke-CsFollowupList { Say-CsFollowups 'followups' $false }
function Invoke-CsFollowupDue  { Say-CsFollowups 'followups_due' $true }

function Invoke-CsFollowupDone {
  $c = $script:Cs; $db = $c.Db; $d = $c.In
  $result = Get-InEnum $d 'result' @('no-reply', 'customer-replied', 'handed-to-staff', 'ended')
  $id = Get-InInt $d 'id' $null 1 2147483647
  $k = $null
  if ($null -eq $id) {
    if (-not $d.ContainsKey('platform') -and -not $d.ContainsKey('customer')) { Fail 'missing-field' 'id (or platform and customer)' }
    $k = Get-InCustomer $d
  }
  $db.Begin()
  try {
    if ($null -ne $id) { $rows = $db.Query("SELECT id, platform, customer, step FROM followups WHERE id=?1 AND session=?2 AND status='active'", @($id, $c.Me)) }
    else { $rows = $db.Query("SELECT id, platform, customer, step FROM followups WHERE key=?1 AND session=?2 AND status='active' ORDER BY id DESC LIMIT 1", @($k.Key, $c.Me)) }
    if ($rows.Length -eq 0) { Fail 'not-found' 'no active follow-up of mine matches' }
    $fid = [long]$rows[0][0]; $plat = $rows[0][1]; $cust = $rows[0][2]; $step = [int]$rows[0][3]
    $rel = Get-CsMyFileRel 'follow-ups.md'
    if ($result -eq 'no-reply' -and $step -lt 5) {
      # The wait is counted from now, the moment this step was done (FLOW 6d), not from the first send.
      $next = $step + 1; $dueT = $c.Now.AddMinutes($script:CsWaits[$next - 1]); $due = Format-CsT $dueT
      [void]$db.Exec('UPDATE followups SET step=?1, due_at=?2 WHERE id=?3', @($next, $due, $fid))
      if ($rel) { Add-CsFileLine $rel (Get-CsFollowupLine $plat $cust ("follow-up step $next of 5 due " + $dueT.ToString('HH:mm', $script:CsInv))) 'followups' $fid }
      $closed = $false
    } else {
      [void]$db.Exec("UPDATE followups SET status='closed', closed_at=?1, result=?2 WHERE id=?3", @($c.NowS, $result, $fid))
      if ($rel) { Add-CsFileLine $rel (Get-CsFollowupLine $plat $cust ('follow-up ended: ' + $result)) 'followups' $fid }
      $closed = $true
    }
    $db.Commit()
  } catch { $db.Rollback(); throw }
  Say-KV 'followup_id' $fid
  if ($closed) { Say 'status: closed'; Say-KV 'result' $result }
  else { Say 'status: active'; Say-KV 'step' "$next of 5"; Say-KV 'next_due' $due }
}

# Used once per session, at its switch: the sequences that were already running in follow-ups.md.
function Invoke-CsFollowupSeed {
  $c = $script:Cs; $db = $c.Db; $d = $c.In
  $items = $null; if ($d.ContainsKey('items')) { $items = $d['items'] }
  if ($null -eq $items) { Fail 'missing-field' 'items' }
  if (-not ($items -is [array]) -or $items.Length -eq 0) { Fail 'bad-field' 'items must be a list with at least one entry' }
  if ($items.Length -gt 200) { Fail 'bad-field' 'items: at most 200 entries' }
  $ready = New-Object System.Collections.ArrayList
  foreach ($it in $items) {
    if (-not ($it -is [System.Collections.IDictionary])) { Fail 'bad-field' 'every item must be an object' }
    $h = @{}; foreach ($key in @($it.Keys)) { $h[[string]$key] = $it[$key] }
    $k = Get-InCustomer $h
    $step = Get-InInt $h 'step' $null 1 5 -Required
    $dueT = ConvertFrom-CsT ((Get-InStr $h 'due' -Required -Max 30).Trim())
    if ($null -eq $dueT) { Fail 'bad-field' 'due must be yyyy-MM-dd HH:mm' }
    [void]$ready.Add(@{ K = $k; Step = $step; Due = (Format-CsT $dueT) })
  }
  $added = 0; $skipped = 0
  $db.Begin()
  try {
    foreach ($r in $ready) {
      # Running seed twice must not double a sequence.
      if ($db.Scalar("SELECT 1 FROM followups WHERE session=?1 AND key=?2 AND status='active'", @($c.Me, $r.K.Key))) { $skipped++; continue }
      [void]$db.Exec("INSERT INTO followups(session, key, platform, customer, reply_id, step, due_at, status, created_at, source) VALUES(?1, ?2, ?3, ?4, NULL, ?5, ?6, 'active', ?7, 'seed')",
        @($c.Me, $r.K.Key, $r.K.Platform, $r.K.Customer, $r.Step, $r.Due, $c.NowS))
      $added++
    }
    $db.Commit()
  } catch { $db.Rollback(); throw }
  Say-KV 'seeded' $added
  Say-KV 'skipped_already_active' $skipped
}

# ---------------------------------------------------------------- approval

# For (session, type): approved outcomes counting back from the newest, stopping at the first edited or
# rejected of that type, or at any approvals.md line of that session the importer could not read.
# The tool only counts. Whether a type may become automatic is main's decision (FLOW 4a), never the tool's.
function Get-CsApprovalRun([string]$Session, [string]$Type) {
  $db = $script:Cs.Db
  $stop = $db.Query("SELECT at, id FROM approvals WHERE session=?1 AND ((type=?2 AND outcome IN ('edited','rejected')) OR outcome='unparsed') ORDER BY at DESC, id DESC LIMIT 1", @($Session, $Type))
  if ($stop.Length -eq 0) { return [int]$db.Scalar("SELECT COUNT(*) FROM approvals WHERE session=?1 AND type=?2 AND outcome='approved'", @($Session, $Type)) }
  return [int]$db.Scalar("SELECT COUNT(*) FROM approvals WHERE session=?1 AND type=?2 AND outcome='approved' AND (at>?3 OR (at=?3 AND id>?4))", @($Session, $Type, $stop[0][0], [long]$stop[0][1]))
}

function Invoke-CsApproval {
  $c = $script:Cs; $db = $c.Db; $d = $c.In
  $k = Get-InCustomer $d
  $type = Get-InEnum $d 'type' $script:CsApprovalTypes 'bad-type'
  $outcome = Get-InEnum $d 'outcome' @('shown', 'approved', 'edited', 'rejected', 'no-answer')
  $note = Get-InStr $d 'note' -Max 4000
  $draft = Get-InStr $d 'draft'
  $db.Begin()
  try {
    [void]$db.Exec("INSERT INTO approvals(at, at_utc, session, platform, customer, key, type, outcome, note, draft, source) VALUES(?1, ?2, ?3, ?4, ?5, ?6, ?7, ?8, ?9, ?10, 'tool')",
      @($c.NowS, $c.NowUtc, $c.Me, $k.Platform, $k.Customer, $k.Key, $type, $outcome, $note, $draft))
    $id = $db.LastId()
    if ($outcome -ne 'shown') {
      $rel = Get-CsMyFileRel 'approvals.md'
      if ($rel) {
        $shownAs = $outcome; if ($outcome -eq 'no-answer') { $shownAs = 'no answer' }      # the old file's spelling
        Add-CsFileLine $rel ($c.NowMin + ' | ' + (ConvertTo-CsSafe $k.Customer) + ' | ' + $k.Platform + ' | ' + $type + ' | ' + $shownAs + ' | ' + (ConvertTo-CsSafe $note)) 'approvals' $id
      }
    }
    $run = Get-CsApprovalRun $c.Me $type
    $db.Commit()
  } catch { $db.Rollback(); throw }
  Say-KV 'approval_id' $id
  Say-KV 'run' $run
}

# ---------------------------------------------------------------- assign

function Invoke-CsAssignAdd {
  $c = $script:Cs; $db = $c.Db; $d = $c.In
  $toRaw = Get-InStr $d 'to' -Required -Max 100
  $kind = Get-InEnum $d 'kind' @('rotation', 'handle', 'note', 'template')
  $k = Get-InCustomer $d
  $text = Get-InStr $d 'text' -Required
  $to = Find-CsRoster $toRaw
  if (-not $to -or -not $to.active) { Fail 'bad-field' 'to must be an active roster session' }
  # Store row only: assignments.md is newest-first, and the tool never inserts into a file.
  [void]$db.Exec("INSERT INTO assignments(at, at_utc, to_session, by_session, kind, platform, customer, key, text, source) VALUES(?1, ?2, ?3, ?4, ?5, ?6, ?7, ?8, ?9, 'tool')",
    @($c.NowS, $c.NowUtc, $to.name, $c.Me, $kind, $k.Platform, $k.Customer, $k.Key, $text))
  Say-KV 'assignment_id' $db.LastId()
  Say-KV 'to' $to.name
}

function Invoke-CsAssignList {
  $c = $script:Cs
  try { $null = Import-CsOneFile 'WhatsApp check' $script:CsAssignRel 'assignments' $true }
  catch { Say 'warn: assignments.md could not be mirrored: read the file yourself' }
  $total = [int]$c.Db.Scalar('SELECT COUNT(*) FROM assignments WHERE to_session=?1 AND handled_at IS NULL', @($c.Me))
  $rows = New-Object System.Collections.ArrayList
  foreach ($r in $c.Db.Query('SELECT id, at, kind, platform, customer, text FROM assignments WHERE to_session=?1 AND handled_at IS NULL ORDER BY at DESC, id DESC LIMIT 20', @($c.Me))) {
    $lines = New-Object System.Collections.ArrayList
    $head = '- id: ' + $r[0] + ' at: ' + $r[1] + ' kind: ' + (Get-CsInline $r[2] 80)
    if ($r[3]) { $head += ' platform: ' + (Get-CsInline $r[3] 40) }
    [void]$lines.Add($head)
    if ($r[4]) { foreach ($l in (New-CsQuote 'customer' $r[4])) { [void]$lines.Add($l) } }
    foreach ($l in (New-CsQuote 'text' $r[5])) { [void]$lines.Add($l) }
    [void]$rows.Add($lines.ToArray())
  }
  Say-List 'assignments' $rows $total
}

function Invoke-CsAssignHandled {
  $c = $script:Cs; $d = $c.In
  $id = Get-InInt $d 'id' $null 1 2147483647 -Required
  $note = Get-InStr $d 'note' -Max 4000
  $n = $c.Db.Exec('UPDATE assignments SET handled_at=?1, handled_note=?2 WHERE id=?3 AND to_session=?4 AND handled_at IS NULL', @($c.NowS, $note, $id, $c.Me))
  if ($n -lt 1) { Fail 'not-found' 'no unhandled assignment of mine has that id' }
  Say-KV 'handled' $id
}

# ---------------------------------------------------------------- log / check-end

function Invoke-CsLog {
  $c = $script:Cs; $db = $c.Db; $d = $c.In
  $kind = Get-InEnum $d 'kind' @('note', 'needs-human', 'signin', 'error', 'fallback', 'sent-approved')
  $summary = Get-InStr $d 'summary' -Required -Max 20000
  $site = Get-InStr $d 'site' -Max 100
  if ($kind -eq 'signin' -and (-not $site -or -not $site.Trim())) { Fail 'missing-field' 'site' }
  $s = ConvertTo-CsSafe $summary
  $head = '- ' + $c.NowMin + $script:CsDot
  switch ($kind) {
    'signin'        { $line = $head + $script:CsKeyEmoji + ' Sign-in needed: ' + (ConvertTo-CsSafe $site.Trim()) + $script:CsDot + $s }
    'needs-human'   { $line = $head + $script:CsWarnSign + ' Needs human: ' + $s }
    'fallback'      { $line = $head + 'store fallback: ' + $s }
    'sent-approved' { $line = $head + 'SENT (approved by staff)' + $script:CsDot + $s }
    default         { $line = $head + $s }
  }
  $db.Begin()
  try {
    $id = Add-CsEvent $kind $summary $site $null $null $null
    $log = Get-CsMyLogRel
    if ($log) { Add-CsFileLine $log $line 'events' $id }
    $db.Commit()
  } catch { $db.Rollback(); throw }
  Say-KV 'event_id' $id
}

function Invoke-CsCheckEnd {
  $c = $script:Cs; $db = $c.Db; $d = $c.In
  $summary = Get-InStr $d 'summary' -Required -Max 20000
  $new = Get-InInt $d 'new' 0 0 100000
  $sent = Get-InInt $d 'sent' 0 0 100000
  $flagged = Get-InInt $d 'flagged' 0 0 100000
  $details = @()
  if ($d.ContainsKey('details') -and $null -ne $d['details']) {
    if (-not ($d['details'] -is [array])) { Fail 'bad-field' 'details must be a list of lines' }
    if ($d['details'].Length -gt 200) { Fail 'bad-field' 'details: at most 200 lines' }
    foreach ($x in $d['details']) {
      if (-not ($x -is [string])) { Fail 'bad-field' 'details must be a list of lines' }
      if ($x.Length -gt 20000) { Fail 'bad-field' 'a details line is longer than 20000 characters' }
      if ($x.Trim()) { $details += $x }
    }
  }
  $db.Begin()
  try {
    $id = Add-CsEvent 'check-end' $summary $null $new $sent $flagged
    $log = Get-CsMyLogRel
    if ($log) { Add-CsFileLine $log ('- ' + $c.NowMin + $script:CsDot + (ConvertTo-CsSafe $summary)) 'events' $id }
    foreach ($x in $details) {
      # each detail is its own row and its own line, so the run log keeps what the reports read today
      $did = Add-CsEvent 'detail' $x $null $null $null $null
      if ($log) { Add-CsFileLine $log ('  - ' + (ConvertTo-CsSafe $x)) 'events' $did }
    }
    $db.Commit()
  } catch { $db.Rollback(); throw }
  Say-KV 'event_id' $id
  Say-KV 'details' $details.Count
}

# ---------------------------------------------------------------- question

function Invoke-CsQuestionAdd {
  $c = $script:Cs; $db = $c.Db; $d = $c.In
  $k = Get-InCustomer $d
  $q = Get-InStr $d 'question' -Required -Max 20000
  $db.Begin()
  try {
    [void]$db.Exec("INSERT INTO questions(at, at_utc, session, platform, customer, question, status) VALUES(?1, ?2, ?3, ?4, ?5, ?6, 'open')",
      @($c.NowS, $c.NowUtc, $c.Me, $k.Platform, $k.Customer, $q))
    $id = $db.LastId()
    $rel = Get-CsMyFileRel 'important-questions.md'
    if ($rel) { Add-CsFileLine $rel ('- ' + $c.Now.ToString('yyyy-MM-dd', $script:CsInv) + $script:CsDot + $k.Platform + $script:CsDot + (ConvertTo-CsSafe $k.Customer) + $script:CsDot + '"' + (ConvertTo-CsSafe $q) + '"' + $script:CsDot + 'open') 'questions' $id }
    $db.Commit()
  } catch { $db.Rollback(); throw }
  Say-KV 'question_id' $id
  Say 'status: open'
}

function Invoke-CsQuestionAnswered {
  $c = $script:Cs; $d = $c.In
  $id = Get-InInt $d 'id' $null 1 2147483647 -Required
  $qn = (Get-InStr $d 'q_number' -Required -Max 40).Trim()
  $note = Get-InStr $d 'note' -Max 4000
  # The asker closes its own question; the queue keeper (Important questions) and Main may close any.
  $any = @('Important questions', 'Main') -contains $c.Me
  $n = $c.Db.Exec("UPDATE questions SET status='answered', q_number=?1, answer_note=?2, answered_at=?3, answered_by=?4 WHERE id=?5 AND (session=?4 OR ?6=1)",
    @($qn, $note, $c.NowS, $c.Me, $id, [int]$any))
  if ($n -lt 1) { Fail 'not-found' 'no question of mine has that id' }
  Say-KV 'question_id' $id
  Say 'status: answered'
}

# ---------------------------------------------------------------- cron

function Invoke-CsCronRegister {
  $c = $script:Cs; $d = $c.In
  $cid = (Get-InStr $d 'cron_id' -Required -Max 64).Trim()
  $purpose = Get-InStr $d 'purpose' -Required -Max 200
  $schedule = Get-InStr $d 'schedule' -Required -Max 200
  $recurring = Get-InBool $d 'recurring' $true
  # Recurring session crons expire 30 days after they are created; one-time crons have no expiry to watch.
  $expires = $null; if ($recurring) { $expires = Format-CsT $c.Now.AddDays(30) }
  [void]$c.Db.Exec('INSERT OR REPLACE INTO crons(session, cron_id, purpose, schedule, recurring, created_at, expires_at) VALUES(?1, ?2, ?3, ?4, ?5, ?6, ?7)',
    @($c.Me, $cid, $purpose, $schedule, $recurring, $c.NowS, $expires))
  Say-KV 'cron_id' $cid
  if ($expires) { Say-KV 'expires_at' $expires } else { Say 'expires_at: none (one-time)' }
}

function Invoke-CsCronList {
  $c = $script:Cs
  $rows = New-Object System.Collections.ArrayList
  foreach ($r in $c.Db.Query('SELECT cron_id, purpose, schedule, recurring, created_at, expires_at FROM crons WHERE session=?1 ORDER BY created_at, cron_id', @($c.Me))) {
    $exp = 'none'; if ($r[5]) { $exp = $r[5] }
    [void]$rows.Add(@('- cron_id: ' + (Get-CsInline $r[0] 64) + ' purpose: ' + (Get-CsInline $r[1] 60) + ' schedule: ' + (Get-CsInline $r[2] 60) + ' recurring: ' + $r[3] + ' created: ' + $r[4] + ' expires: ' + $exp))
  }
  Say-List 'crons' $rows
}

function Invoke-CsCronRemove {
  $c = $script:Cs
  $cid = (Get-InStr $c.In 'cron_id' -Required -Max 64).Trim()
  $n = $c.Db.Exec('DELETE FROM crons WHERE session=?1 AND cron_id=?2', @($c.Me, $cid))
  if ($n -ge 1) { Say 'result: REMOVED' } else { Say 'result: NONE (no cron of mine has that id)' }
}
