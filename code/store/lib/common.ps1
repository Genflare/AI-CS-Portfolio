# CS store: shared helpers and the dispatcher (SPEC.md 1.1). ASCII only: every non-ASCII character is built in code.
# Dot-sourced by cs.ps1 (one call = one process) and by tests\worker.ps1 (many calls in one process).

$script:CsSchemaVersion = 1          # raise together with a new "-- @migration N" block in schema.sql
$script:CsDefaultStore  = 'C:CSStore\store'
$script:CsDefaultRoot   = '<OneDrive>'
$script:CsDefaultTarget = 'C:CSStore\bin'
$script:CsInv   = [Globalization.CultureInfo]::InvariantCulture
$script:CsUtf8  = New-Object System.Text.UTF8Encoding($false)
$script:CsSha   = New-Object System.Security.Cryptography.SHA256CryptoServiceProvider

$script:CsMid      = [string][char]0x00B7                 # middle dot, the column separator of the old files
$script:CsDot      = ' ' + $script:CsMid + ' '
$script:CsBullet   = [string][char]0x2022                 # what a middle dot inside a field becomes
$script:CsBar      = [string][char]0x00A6                 # what a pipe inside a field becomes
$script:CsBreak    = ' ' + [char]0x23CE + ' '             # what a line break inside a field becomes
$script:CsKeyEmoji = [char]::ConvertFromUtf32(0x1F511)
$script:CsWarnSign = [string][char]0x26A0
$script:CsArrow    = [string][char]0x2192
$script:CsEllipsis = [string][char]0x2026

$script:CsPlatforms     = @('whatsapp','messenger','instagram','tiktok','webchat','telegram','email','alibaba','duoke','shopee','lazada','tiktok-shop')
$script:CsApprovalTypes = @('welcome','price-estimate','moq','lead-time','shipping','sample','payment-details','catalogue','follow-up-nudge','product-info','certificates','holding-line','meeting','complaint','other')
$script:CsWaits         = @(1, 2, 5, 15, 30)             # minutes before follow-up step 1..5, each from the previous step
$script:CsHouseNames    = @('Main', 'Review')
$script:CsListCap       = 20
$script:CsAssignRel     = 'Customer Service\_Shared\checks\assignments.md'
$script:CsSkincareLockRel    = 'Customer Service - Skincare Brand\Skincare\browser-lock.md'
$script:CsReportLockRel = 'AUTO-REPLY\Weekly Report\report-lock.md'
$script:CsBreakRx       = '\r\n|[\n\r\u000B\u000C\u0085\u2028\u2029]'
$script:CsClaimRx       = New-Object regex ('^(?:-\s+)?(\d{4}-\d{2}-\d{2} \d{2}:\d{2})\s+' + $script:CsMid + '\s+(.*)$')
$script:CsMidSplitRx    = New-Object regex ('\s+' + $script:CsMid + '\s+')

# ---------------------------------------------------------------- output

function Say([string]$Line) { $script:CsOut.Add($Line) }

# A value the tool or a session produced (ids, times, names from the fixed lists): one line, never a quote.
function Get-CsInline($Value, [int]$Max = 160) {
  if ($null -eq $Value) { return '' }
  $s = [regex]::Replace([string]$Value, '[\u0000-\u001F\u007F-\u009F\u2028\u2029]+', ' ').Trim()
  if ($s.Length -gt $Max) { $s = $s.Substring(0, $Max) + '...' }
  return $s
}

function Say-KV([string]$Key, $Value) { Say ($Key + ': ' + (Get-CsInline $Value)) }

# THE customer-text rule (SPEC 1): anything a customer wrote or chose goes on its own lines, each starting
# with "> ", under a label. Every verb prints customer text through this one function.
function New-CsQuote([string]$Label, $Text, [string]$Indent = '  ') {
  $out = New-Object System.Collections.ArrayList
  $t = ''; if ($null -ne $Text) { $t = [string]$Text }
  $total = $t.Length; $note = ''
  if ($total -gt 600) {
    $cut = 600; if ([char]::IsHighSurrogate($t[$cut - 1])) { $cut-- }
    $t = $t.Substring(0, $cut); $note = " (first $cut of $total characters)"
  }
  $lines = @([regex]::Split($t, $script:CsBreakRx))
  if ($lines.Count -gt 8) { $lines = $lines[0..7]; if (-not $note) { $note = ' (first 8 lines)' } }
  if ($Label) { [void]$out.Add($Indent + $Label + $note + ':') }
  foreach ($l in $lines) { [void]$out.Add($Indent + '> ' + [regex]::Replace($l, '[\u0000-\u001F\u007F-\u009F]', ' ')) }
  return ,$out.ToArray()
}

function Say-Quote([string]$Label, $Text, [string]$Indent = '  ') {
  foreach ($l in (New-CsQuote $Label $Text $Indent)) { Say $l }
}

# Prints "title: <count>", at most 20 rows, then "+N more" (SPEC 2). $Rows is an ArrayList; each row
# is an array of ready lines. $Total is given when the query itself was limited.
function Say-List([string]$Title, $Rows, [int]$Total = -1) {
  $count = 0; if ($null -ne $Rows) { $count = $Rows.Count }
  if ($Total -lt $count) { $Total = $count }
  Say ($Title + ': ' + $Total)
  $n = [Math]::Min($count, $script:CsListCap)
  for ($i = 0; $i -lt $n; $i++) { foreach ($l in @($Rows[$i])) { Say $l } }
  if ($Total -gt $n) { Say ('+' + ($Total - $n) + ' more') }
}

function Fail([string]$Code, [string]$Message, [int]$ExitCode = 1) { throw (New-Object CsFail($Code, $Message, $ExitCode)) }

# ---------------------------------------------------------------- time

function Format-CsT([DateTime]$d)   { return $d.ToString('yyyy-MM-dd HH:mm:ss', $script:CsInv) }
function Format-CsMin([DateTime]$d) { return $d.ToString('yyyy-MM-dd HH:mm', $script:CsInv) }
function Format-CsUtc([DateTime]$localMyt) { return $localMyt.AddHours(-8).ToString("yyyy-MM-dd'T'HH:mm:ss'Z'", $script:CsInv) }

function ConvertFrom-CsT([string]$s) {
  $d = [DateTime]::MinValue
  $formats = [string[]]@('yyyy-MM-dd HH:mm:ss', 'yyyy-MM-dd HH:mm', 'yyyy-MM-dd')
  if ([DateTime]::TryParseExact($s, $formats, $script:CsInv, [Globalization.DateTimeStyles]::None, [ref]$d)) { return $d }
  return $null
}

function Test-CsUnderStoreRoot([string]$Path) {
  try { $full = [IO.Path]::GetFullPath($Path).TrimEnd('\') } catch { return $false }
  return ($full -ieq 'C:CSStore' -or $full.StartsWith('C:CSStore\', [StringComparison]::OrdinalIgnoreCase))
}

# Malaysia time, whatever the PC's time zone. CS_NOW lets the tests move the clock, but never on the live store.
function Get-CsNow([string]$StoreDir) {
  $n = [DateTime]::UtcNow.AddHours(8)
  if ($env:CS_NOW -and -not (Test-CsUnderStoreRoot $StoreDir)) {
    $t = ConvertFrom-CsT $env:CS_NOW
    if ($null -eq $t) { Fail 'bad-cs-now' 'CS_NOW must be yyyy-MM-dd HH:mm:ss' }
    $n = $t
  }
  return (New-Object DateTime($n.Year, $n.Month, $n.Day, $n.Hour, $n.Minute, $n.Second))
}

# ---------------------------------------------------------------- text safety and keys

# SPEC 1: every field is made safe before it is appended to a file, so no field can forge a second
# line or a second column.
function ConvertTo-CsSafe($Value) {
  if ($null -eq $Value) { return '' }
  $s = [regex]::Replace([string]$Value, $script:CsBreakRx, $script:CsBreak)
  $s = $s.Replace("`t", ' ')
  $s = [regex]::Replace($s, '[\u0000-\u001F\u007F-\u009F]', '')
  return $s.Replace($script:CsMid, $script:CsBullet).Replace('|', $script:CsBar)
}

function Get-CsHash([string]$Text) {
  return [BitConverter]::ToString($script:CsSha.ComputeHash($script:CsUtf8.GetBytes($Text))).Replace('-', '').ToLowerInvariant()
}

# Strict: what a verb accepts. Anything outside the fixed list is refused.
function Get-CsPlatform($Raw) {
  $p = ''; if ($null -ne $Raw) { $p = ([string]$Raw).Trim().ToLowerInvariant() }
  if ($script:CsPlatforms -notcontains $p) { Fail 'bad-platform' ('platform must be one of: ' + ($script:CsPlatforms -join ', ')) }
  return $p
}

# Loose: for a line a model wrote by hand ("Shopee (shop name)", "TikTok Shop"). Returns $null when unsure.
function Get-CsPlatformLoose([string]$Raw) {
  if (-not $Raw) { return $null }
  $p = [regex]::Replace($Raw, '\(.*?\)', ' ')
  $p = ([regex]::Replace($p, '\s+', ' ')).Trim().ToLowerInvariant().Replace(' ', '-')
  if ($p -eq 'tiktokshop') { $p = 'tiktok-shop' }
  if ($script:CsPlatforms -contains $p) { return $p }
  return $null
}

# The comparison form of a customer: trimmed, lower case, inner spaces collapsed; at least 70% digits
# (of its non-space characters) -> the digits only. Made safe first, so a value read back from a file
# line gives the same key as the value that was written.
function Get-CsCustKey($Customer) {
  $n = ([regex]::Replace((ConvertTo-CsSafe $Customer), '\s+', ' ')).Trim().ToLowerInvariant()
  $nonSpace = $n.Replace(' ', '').Length
  $digits = [regex]::Replace($n, '[^0-9]', '')
  if ($nonSpace -gt 0 -and ($digits.Length * 10) -ge ($nonSpace * 7)) { return $digits }
  return $n
}

function Test-CsCustomer($Customer) {
  $s = ''; if ($null -ne $Customer) { $s = ([string]$Customer).Trim() }
  if ($s.Length -lt 3) { Fail 'bad-customer' 'customer must be the full phone number or the platform handle (3 characters or more)' }
  if ($s.Contains($script:CsEllipsis) -or $s.Contains('*')) { Fail 'bad-customer' 'customer is masked: give every digit of the number, or the platform handle' }
  if ($s.Length -gt 200) { Fail 'bad-customer' 'customer is longer than 200 characters' }
}

function Get-CsKey([string]$Platform, $Customer) { return $Platform + '/' + (Get-CsCustKey $Customer) }

# ---------------------------------------------------------------- files

# Reads a text file without locking out a session that is appending to it. $null when the file is missing.
function Read-CsFile([string]$Path, [int]$Tries = 3, [int]$WaitMs = 120) {
  for ($i = 1; ; $i++) {
    if (-not [IO.File]::Exists($Path)) { return $null }
    try {
      $fs = New-Object IO.FileStream($Path, [IO.FileMode]::Open, [IO.FileAccess]::Read, ([IO.FileShare]'ReadWrite, Delete'))
      try { $sr = New-Object IO.StreamReader($fs, $script:CsUtf8, $true); return $sr.ReadToEnd() } finally { $fs.Dispose() }
    } catch {
      if ($i -ge $Tries) { throw }
      Start-Sleep -Milliseconds $WaitMs
    }
  }
}

function Read-CsBytes([string]$Path) {
  $fs = New-Object IO.FileStream($Path, [IO.FileMode]::Open, [IO.FileAccess]::Read, ([IO.FileShare]'ReadWrite, Delete'))
  try { $b = New-Object byte[] $fs.Length; $o = 0; while ($o -lt $b.Length) { $r = $fs.Read($b, $o, $b.Length - $o); if ($r -le 0) { break }; $o += $r }; return ,$b } finally { $fs.Dispose() }
}

function Get-CsFileHash([string]$Path) {
  if (-not [IO.File]::Exists($Path)) { return 'missing' }
  try { return [BitConverter]::ToString($script:CsSha.ComputeHash((Read-CsBytes $Path))).Replace('-', '').ToLowerInvariant() } catch { return 'unreadable' }
}

function Get-CsLines([string]$Text) {
  if ($null -eq $Text) { return ,@() }
  $a = $Text.Split([char]10)
  for ($i = 0; $i -lt $a.Length; $i++) { if ($a[$i].EndsWith("`r")) { $a[$i] = $a[$i].Substring(0, $a[$i].Length - 1) } }
  return ,$a
}

# The only way the tool touches an old file: append. Never rewrites, replaces, truncates or inserts.
# Up to 5 tries on a sharing error. A missing folder or a read-only file fails at once.
function Add-CsTextToFile([string]$Path, [string]$Text) {
  $dir = [IO.Path]::GetDirectoryName($Path)
  if (-not [IO.Directory]::Exists($dir)) { throw (New-Object IO.DirectoryNotFoundException('folder not found')) }
  for ($i = 1; ; $i++) {
    try {
      $prefix = ''
      if ([IO.File]::Exists($Path)) {
        # A hand-written file may end without a line break; our line must still start on its own line.
        $fs = New-Object IO.FileStream($Path, [IO.FileMode]::Open, [IO.FileAccess]::Read, ([IO.FileShare]'ReadWrite, Delete'))
        try { if ($fs.Length -gt 0) { [void]$fs.Seek(-1, [IO.SeekOrigin]::End); if ($fs.ReadByte() -ne 10) { $prefix = "`n" } } } finally { $fs.Dispose() }
      }
      [IO.File]::AppendAllText($Path, $prefix + $Text, $script:CsUtf8)
      return
    } catch {
      $e = $_.Exception.GetBaseException()
      $sharing = ($e -is [IO.IOException]) -and -not ($e -is [IO.FileNotFoundException]) -and -not ($e -is [IO.DirectoryNotFoundException])
      if ($sharing -and $i -lt 5) { Start-Sleep -Milliseconds (150 * $i); continue }
      throw
    }
  }
}

# For the tool's OWN files only (views, deployed copies, offsite backups): write beside, then swap in.
function Write-CsOwnFile([string]$Path, [byte[]]$Bytes) {
  $dir = [IO.Path]::GetDirectoryName($Path)
  if (-not [IO.Directory]::Exists($dir)) { [void][IO.Directory]::CreateDirectory($dir) }
  $tmp = $Path + '.tmp-' + [Guid]::NewGuid().ToString('N').Substring(0, 8)
  [IO.File]::WriteAllBytes($tmp, $Bytes)
  try {
    if ([IO.File]::Exists($Path)) { [IO.File]::Replace($tmp, $Path, $null) } else { [IO.File]::Move($tmp, $Path) }
  } catch { try { [IO.File]::Delete($tmp) } catch { }; throw }
}

# ---------------------------------------------------------------- switch, input, database, roster

# STORE-STATUS.md. Missing, unreadable after 3 retries, or anything unclear means OFF.
function Read-CsSwitch([string]$Root) {
  $sw = @{ Global = 'OFF'; Modes = @{}; Found = $false }
  $path = Join-Path $Root 'AUTO-REPLY\Store\STORE-STATUS.md'
  $text = $null
  try { $text = Read-CsFile $path 4 250 } catch { $text = $null }
  if ($null -eq $text) { return $sw }
  $sw.Found = $true
  foreach ($line in (Get-CsLines $text)) {
    $m = [regex]::Match($line, '^\s*([^:#]+?)\s*:\s*([A-Za-z\-]+)\s*$')
    if (-not $m.Success) { continue }
    $name = $m.Groups[1].Value; $val = $m.Groups[2].Value.ToUpperInvariant()
    if ($name -ieq 'global') { if ($val -eq 'ON') { $sw.Global = 'ON' } else { $sw.Global = 'OFF' } }
    elseif (@('OFF', 'WRITE-BOTH', 'STORE') -contains $val) { $sw.Modes[$name] = $val }
    else { $sw.Modes[$name] = 'OFF' }
  }
  return $sw
}

function Get-CsMode($Switch, [string]$Session) {
  if ($Switch.Global -ne 'ON') { return 'OFF' }
  if ($Switch.Modes.ContainsKey($Session)) { return $Switch.Modes[$Session] }
  return 'OFF'
}

# The -In file: UTF-8 JSON (BOM tolerated), one object. Deleted once it has been read successfully
# (SPEC 2), kept when it could not be parsed so the session can look at it.
function Read-CsInFile([string]$Path) {
  if (-not $Path) { Fail 'missing-in' 'this verb needs -In <json file>' }
  if (-not [IO.File]::Exists($Path)) { Fail 'in-not-found' 'the -In file does not exist' }
  $obj = $null
  try {
    $text = Read-CsFile $Path
    Add-Type -AssemblyName System.Web.Extensions
    $ser = New-Object System.Web.Script.Serialization.JavaScriptSerializer
    $ser.MaxJsonLength = 33554432
    $obj = $ser.DeserializeObject($text)
  } catch { Fail 'bad-json' 'the -In file is not valid JSON' }
  if (-not ($obj -is [System.Collections.IDictionary])) { Fail 'bad-json' 'the -In file must hold one JSON object' }
  $h = @{}
  foreach ($k in @($obj.Keys)) { $h[[string]$k] = $obj[$k] }
  try { [IO.File]::Delete($Path) } catch { }
  return $h
}

function Get-InStr($d, [string]$Name, [switch]$Required, [int]$Max = 1000000) {
  $v = $null; if ($d.ContainsKey($Name)) { $v = $d[$Name] }
  if ($null -eq $v) { if ($Required) { Fail 'missing-field' $Name }; return $null }
  if ($v -is [int] -or $v -is [long] -or $v -is [decimal] -or $v -is [double]) { $v = ([IConvertible]$v).ToString($script:CsInv) }
  if (-not ($v -is [string])) { Fail 'bad-field' "$Name must be text" }
  if ($Required -and $v.Trim().Length -eq 0) { Fail 'missing-field' $Name }
  if ($v.Length -gt $Max) { Fail 'bad-field' "$Name is longer than $Max characters" }
  return $v
}

function Get-InInt($d, [string]$Name, $Default, [int]$Min, [int]$Max, [switch]$Required) {
  $v = $null; if ($d.ContainsKey($Name)) { $v = $d[$Name] }
  if ($null -eq $v) { if ($Required) { Fail 'missing-field' $Name }; return $Default }
  $n = 0
  if ($v -is [int]) { $n = $v }
  elseif ($v -is [string] -and [int]::TryParse($v.Trim(), [ref]$n)) { }
  else { Fail 'bad-field' "$Name must be a whole number" }
  if ($n -lt $Min -or $n -gt $Max) { Fail 'bad-field' "$Name must be between $Min and $Max" }
  return [int]$n
}

function Get-InBool($d, [string]$Name, [bool]$Default) {
  $v = $null; if ($d.ContainsKey($Name)) { $v = $d[$Name] }
  if ($null -eq $v) { return $Default }
  if ($v -is [bool]) { return $v }
  if ($v -is [string]) { if ($v -ieq 'true') { return $true }; if ($v -ieq 'false') { return $false } }
  if ($v -is [int]) { if ($v -eq 1) { return $true }; if ($v -eq 0) { return $false } }
  Fail 'bad-field' "$Name must be true or false"
}

function Get-InEnum($d, [string]$Name, [string[]]$Allowed, [string]$Code = 'bad-field') {
  $v = Get-InStr $d $Name -Required -Max 100
  $v = $v.Trim().ToLowerInvariant()
  if ($Allowed -notcontains $v) { Fail $Code ("$Name must be one of: " + ($Allowed -join ', ')) }
  return $v
}

# platform + customer (+ optional shop), validated, with the comparison key.
function Get-InCustomer($d) {
  $rawP = Get-InStr $d 'platform' -Required -Max 100
  $cust = Get-InStr $d 'customer' -Required -Max 100000
  $p = Get-CsPlatform $rawP
  Test-CsCustomer $cust
  $cust = $cust.Trim()
  $shop = Get-InStr $d 'shop' -Max 200
  return @{ Platform = $p; Customer = $cust; Shop = $shop; Key = (Get-CsKey $p $cust) }
}

function Open-CsDb([string]$StoreDir) {
  $db = New-Object CsDb((Join-Path $StoreDir 'cs.db'), $false)
  try {
    $v = 0
    if ($db.Scalar("SELECT 1 FROM sqlite_master WHERE type='table' AND name='meta'", $null)) {
      $v = [int]$db.Scalar("SELECT value FROM meta WHERE key='schema_version'", $null)
    }
    if ($v -gt $script:CsSchemaVersion) { Fail 'schema-newer' "the database is schema $v, this copy of the tool knows $($script:CsSchemaVersion): deploy the newer tool" }
    if ($v -lt $script:CsSchemaVersion) { Update-CsSchema $db }
    return $db
  } catch { $db.Dispose(); throw }
}

function Update-CsSchema($db) {
  $blocks = @{}; $cur = 0
  foreach ($line in (Get-CsLines (Read-CsFile (Join-Path $script:CsHome 'schema.sql')))) {
    $m = [regex]::Match($line, '^-- @migration (\d+)\s*$')
    if ($m.Success) { $cur = [int]$m.Groups[1].Value; $blocks[$cur] = New-Object System.Text.StringBuilder; continue }
    if ($cur -gt 0) { [void]$blocks[$cur].Append($line).Append("`n") }
  }
  $db.Begin()
  try {
    # Read the version again inside the write lock: another process may have migrated while we waited.
    $v = 0
    if ($db.Scalar("SELECT 1 FROM sqlite_master WHERE type='table' AND name='meta'", $null)) {
      $v = [int]$db.Scalar("SELECT value FROM meta WHERE key='schema_version'", $null)
    }
    for ($n = $v + 1; $n -le $script:CsSchemaVersion; $n++) {
      if (-not $blocks.ContainsKey($n)) { Fail 'schema-missing' "schema.sql has no migration $n" }
      $db.Script($blocks[$n].ToString())
      [void]$db.Exec("INSERT OR REPLACE INTO meta(key, value) VALUES('schema_version', ?1)", @([string]$n))
    }
    [void]$db.Exec("INSERT OR IGNORE INTO meta(key, value) VALUES('created_at', ?1)", @((Format-CsT (Get-CsNow $script:Cs.Store))))
    $db.Commit()
  } catch { $db.Rollback(); throw }
}

function Get-CsMeta([string]$Key) { return $script:Cs.Db.Scalar('SELECT value FROM meta WHERE key=?1', @($Key)) }
function Set-CsMeta([string]$Key, $Value) { [void]$script:Cs.Db.Exec('INSERT OR REPLACE INTO meta(key, value) VALUES(?1, ?2)', @($Key, $Value)) }

function Read-CsRosterTable {
  $c = $script:Cs
  $list = New-Object System.Collections.ArrayList
  foreach ($r in $c.Db.Query('SELECT name, kind, staff, brand, folder, session_id, log_file, log_order, cover, active FROM roster ORDER BY rowid', $null)) {
    [void]$list.Add(@{ name = $r[0]; kind = $r[1]; staff = $r[2]; brand = $r[3]; folder = $r[4]; session_id = $r[5]; log_file = $r[6]; log_order = $r[7]; cover = $r[8]; active = ($r[9] -eq '1') })
  }
  $c.Roster = $list
}

function Find-CsRoster([string]$Name) {
  $n = ([regex]::Replace($Name, '\s+', ' ')).Trim()
  foreach ($r in $script:Cs.Roster) { if ($r.name -ieq $n) { return $r } }
  return $null
}

function Read-CsRosterJson {
  $path = Join-Path $script:Cs.Root 'AUTO-REPLY\Store\roster.json'
  $text = Read-CsFile $path
  if ($null -eq $text) { Fail 'no-roster' 'roster.json not found in <Root>\AUTO-REPLY\Store' }
  $arr = $null
  try {
    Add-Type -AssemblyName System.Web.Extensions
    $arr = (New-Object System.Web.Script.Serialization.JavaScriptSerializer).DeserializeObject($text)
  } catch { Fail 'bad-roster' 'roster.json is not valid JSON' }
  if (-not ($arr -is [array])) { Fail 'bad-roster' 'roster.json must be a JSON array' }
  $list = New-Object System.Collections.ArrayList; $seen = @{}
  foreach ($o in $arr) {
    if (-not ($o -is [System.Collections.IDictionary])) { Fail 'bad-roster' 'every roster entry must be an object' }
    $h = @{}; foreach ($k in @($o.Keys)) { $h[[string]$k] = $o[$k] }
    $name = ([regex]::Replace([string]$h['name'], '\s+', ' ')).Trim()
    if (-not $name) { Fail 'bad-roster' 'a roster entry has no name' }
    if ($seen.ContainsKey($name)) { Fail 'bad-roster' "roster name twice: $name" }
    $seen[$name] = $true
    $order = 'append'; if ($h['log_order']) { $order = ([string]$h['log_order']).ToLowerInvariant() }
    if (@('append', 'prepend') -notcontains $order) { Fail 'bad-roster' "log_order of $name must be append or prepend" }
    $active = $true; if ($h.ContainsKey('active') -and $h['active'] -is [bool]) { $active = $h['active'] }
    $folder = ''; if ($h['folder']) { $folder = ([string]$h['folder']).Trim().TrimEnd('\') }
    if ($folder -and ([IO.Path]::IsPathRooted($folder) -or $folder.Contains('..'))) { Fail 'bad-roster' "folder of $name must be a path inside the company folder" }
    [void]$list.Add(@{ name = $name; kind = [string]$h['kind']; staff = [string]$h['staff']; brand = [string]$h['brand']; folder = $folder
        session_id = [string]$h['session_id']; log_file = [string]$h['log_file']; log_order = $order; cover = [string]$h['cover']; active = $active })
  }
  return ,$list
}

# ---------------------------------------------------------------- WRITE-BOTH lines

# Called inside the verb's transaction. Registers the line in import_raw (parsed = 2, linked to its
# store row) so the importer never loads it again, and queues the append for after the commit.
function Add-CsFileLine([string]$Rel, [string]$Line, [string]$Table, $RowId) {
  $c = $script:Cs
  [void]$c.Db.Exec('INSERT INTO import_raw(session, file, line_no, hash, text, parsed, row_table, row_id, imported_at) VALUES(?1, ?2, NULL, ?3, ?4, 2, ?5, ?6, ?7)',
    @($c.Me, $Rel, (Get-CsHash $Line), $Line, $Table, $RowId, $c.NowS))
  [void]$c.Pending.Add(@{ Rel = $Rel; Line = $Line })
}

function Get-CsMyFileRel([string]$Name) {
  $r = $script:Cs.MeRow
  if (-not $r -or -not $r.folder) { return $null }      # a session without a folder (Main, Review) has no old files
  return ($r.folder + '\' + $Name)
}

# The run log, but only when it is an append-order file: the tool never writes to a newest-first file.
function Get-CsMyLogRel {
  $r = $script:Cs.MeRow
  if (-not $r -or -not $r.folder -or -not $r.log_file -or $r.log_order -ne 'append') { return $null }
  return ($r.folder + '\' + $r.log_file)
}

# After the commit: one append per file. A failed append never fails the verb (the store row is
# committed): it is reported, logged as a 'fallback' event, and "report diff" lists the missing line.
function Write-CsPending {
  $c = $script:Cs
  if ($c.Pending.Count -eq 0) { return }
  $order = New-Object System.Collections.ArrayList; $by = @{}
  foreach ($p in $c.Pending) {
    if (-not $by.ContainsKey($p.Rel)) { $by[$p.Rel] = New-Object System.Text.StringBuilder; [void]$order.Add($p.Rel) }
    [void]$by[$p.Rel].Append($p.Line).Append("`n")
  }
  $c.Pending.Clear()
  foreach ($rel in $order) {
    try { Add-CsTextToFile (Join-Path $c.Root $rel) $by[$rel].ToString() }
    catch {
      Say ('warn: file-append-failed ' + $rel)
      try {
        [void]$c.Db.Exec("INSERT INTO events(at, at_utc, session, kind, summary, source) VALUES(?1, ?2, ?3, 'fallback', ?4, 'tool')",
          @($c.NowS, $c.NowUtc, $c.Me, ('file-append-failed ' + $rel)))
      } catch { Say 'warn: could not record the failed append in events' }
    }
  }
}

# ---------------------------------------------------------------- old files other sessions still write

# Step 1 of "claim": the last 60 lines of every other session's claims.md, whatever its mode, kept when
# the leading time is within $Minutes. A later "released" line for the same customer cancels a claim.
function Get-CsClaimFileLines([int]$Minutes) {
  $c = $script:Cs; $res = New-Object System.Collections.ArrayList
  $cut = $c.Now.AddMinutes(-$Minutes)
  foreach ($r in $c.Roster) {
    if (-not $r.active -or -not $r.folder -or $r.name -eq $c.Me) { continue }
    $text = $null
    try { $text = Read-CsFile (Join-Path $c.Root ($r.folder + '\claims.md')) }
    catch { Say ('warn: claims-file-unreadable ' + $r.name); continue }
    if ($null -eq $text) { continue }
    $all = @((Get-CsLines $text) | Where-Object { $_.Trim().Length -gt 0 })
    $live = New-Object System.Collections.ArrayList
    for ($i = [Math]::Max(0, $all.Count - 60); $i -lt $all.Count; $i++) {
      $line = $all[$i].Trim()
      $m = $script:CsClaimRx.Match($line)
      if (-not $m.Success) { continue }
      $t = ConvertFrom-CsT $m.Groups[1].Value
      if ($null -eq $t) { continue }
      $parts = @($script:CsMidSplitRx.Split($m.Groups[2].Value))
      $plat = $null; $ck = $null
      if ($parts.Count -ge 2) { $plat = Get-CsPlatformLoose $parts[0]; $ck = Get-CsCustKey $parts[1] }
      $isRelease = $false
      for ($k = 2; $k -lt $parts.Count; $k++) { if ($parts[$k] -match '^\s*released') { $isRelease = $true } }
      if ($isRelease) {
        if ($ck) { foreach ($old in @($live)) { if ($old.CustKey -eq $ck -and $old.Platform -eq $plat) { $live.Remove($old) } } }
        continue
      }
      if ($t -lt $cut) { continue }
      [void]$live.Add(@{ Session = $r.name; Line = $line; Time = $t; Platform = $plat; CustKey = $ck })
    }
    foreach ($l in $live) { [void]$res.Add($l) }
  }
  return ,$res
}

# First non-blank line of a one-line lock file, or $null.
function Get-CsLockFileLine([string]$Rel) {
  $text = $null
  try { $text = Read-CsFile (Join-Path $script:Cs.Root $Rel) } catch { return '(unreadable)' }
  if ($null -eq $text) { return $null }
  foreach ($l in (Get-CsLines $text)) { if ($l.Trim()) { return $l.Trim() } }
  return ''
}

# "LOCKED until <time>" with a time still ahead of now -> that time, else $null.
# The files carry a clock time only (HH:MM:SS), so a time more than 12 hours away is read as the other day.
function Get-CsLockedUntil([string]$Line) {
  if (-not $Line) { return $null }
  $m = [regex]::Match($Line, 'LOCKED until\s+(?:(\d{4}-\d{2}-\d{2})[ T])?(\d{1,2}):(\d{2})(?::(\d{2}))?')
  if (-not $m.Success) { return $null }
  $now = $script:Cs.Now
  $sec = 0; if ($m.Groups[4].Success) { $sec = [int]$m.Groups[4].Value }
  $h = [int]$m.Groups[2].Value; $mi = [int]$m.Groups[3].Value
  if ($h -gt 23 -or $mi -gt 59 -or $sec -gt 59) { return $null }
  if ($m.Groups[1].Success) {
    $day = ConvertFrom-CsT $m.Groups[1].Value
    if ($null -eq $day) { return $null }
    $u = $day.AddHours($h).AddMinutes($mi).AddSeconds($sec)
  } else {
    $u = $now.Date.AddHours($h).AddMinutes($mi).AddSeconds($sec)
    if ($u -lt $now.AddHours(-12)) { $u = $u.AddDays(1) } elseif ($u -gt $now.AddHours(12)) { $u = $u.AddDays(-1) }
  }
  if ($u -gt $now) { return $u }
  return $null
}

# ---------------------------------------------------------------- the dispatcher

# fn = function; in = needs -In; house = housekeeping (Main and Review, works whatever the switch says);
# who = extra limit on the caller; noMe = -Me optional.
$script:CsVerbs = @{
  'check-start'       = @{ fn = 'Invoke-CsCheckStart' }
  'claim'             = @{ fn = 'Invoke-CsClaim'; in = $true }
  'release'           = @{ fn = 'Invoke-CsRelease'; in = $true }
  'lock status'       = @{ fn = 'Invoke-CsLockStatus' }
  'lock acquire'      = @{ fn = 'Invoke-CsLockAcquire'; in = $true; storeOnly = $true }
  'lock release'      = @{ fn = 'Invoke-CsLockRelease'; in = $true; storeOnly = $true }
  'reply-log'         = @{ fn = 'Invoke-CsReplyLog'; in = $true }
  'followup list'     = @{ fn = 'Invoke-CsFollowupList' }
  'followup due'      = @{ fn = 'Invoke-CsFollowupDue' }
  'followup done'     = @{ fn = 'Invoke-CsFollowupDone'; in = $true }
  'followup seed'     = @{ fn = 'Invoke-CsFollowupSeed'; in = $true }
  'approval'          = @{ fn = 'Invoke-CsApproval'; in = $true }
  'assign add'        = @{ fn = 'Invoke-CsAssignAdd'; in = $true; who = @('WhatsApp check', 'Main') }
  'assign list'       = @{ fn = 'Invoke-CsAssignList' }
  'assign handled'    = @{ fn = 'Invoke-CsAssignHandled'; in = $true }
  'log'               = @{ fn = 'Invoke-CsLog'; in = $true }
  'check-end'         = @{ fn = 'Invoke-CsCheckEnd'; in = $true }
  'question add'      = @{ fn = 'Invoke-CsQuestionAdd'; in = $true }
  'question answered' = @{ fn = 'Invoke-CsQuestionAnswered'; in = $true }
  'cron register'     = @{ fn = 'Invoke-CsCronRegister'; in = $true }
  'cron list'         = @{ fn = 'Invoke-CsCronList' }
  'cron remove'       = @{ fn = 'Invoke-CsCronRemove'; in = $true }
  'health'            = @{ fn = 'Invoke-CsHealth'; house = $true; noMe = $true }
  'backup local'      = @{ fn = 'Invoke-CsBackupLocal'; house = $true }
  'backup offsite'    = @{ fn = 'Invoke-CsBackupOffsite'; house = $true }
  'backup auto'       = @{ fn = 'Invoke-CsBackupAuto'; house = $true }
  'backup verify'     = @{ fn = 'Invoke-CsBackupVerify'; house = $true }
  'restore'           = @{ fn = 'Invoke-CsRestore'; house = $true; in = $true }
  'import'            = @{ fn = 'Invoke-CsImport'; house = $true }
  'report approvals'  = @{ fn = 'Invoke-CsReportApprovals'; house = $true }
  'report diff'       = @{ fn = 'Invoke-CsReportDiff'; house = $true }
  'export'            = @{ fn = 'Invoke-CsExport'; house = $true }
  'deploy'            = @{ fn = 'Invoke-CsDeploy'; house = $true; who = @('Review') }
  'roster sync'       = @{ fn = 'Invoke-CsRosterSync'; house = $true }
}

# One call. Returns @{ Code = <exit code>; Lines = <output lines> }. Never throws.
function Invoke-CsCall {
  param([string]$Verb, [string]$Action, [string]$Me, [string]$InPath, $InData, [string]$Store, [string]$Root, [string]$Target, [string]$Source)
  $script:CsOut = New-Object System.Collections.Generic.List[string]
  $c = @{ Db = $null; Pending = (New-Object System.Collections.ArrayList); ExitCode = 0; FirstLine = $null; Roster = @(); MeRow = $null; Me = $null; Mode = 'OFF' }
  $script:Cs = $c
  $label = ''
  try {
    $v = ''; if ($Verb) { $v = $Verb.Trim().ToLowerInvariant() }
    $a = ''; if ($Action) { $a = $Action.Trim().ToLowerInvariant() }
    $label = $v; if ($a) { $label = "$v $a" }
    if (-not $script:CsVerbs.ContainsKey($label)) { Fail 'unknown-verb' 'see README.md for the verbs' }
    $entry = $script:CsVerbs[$label]

    if (-not $Root)  { $Root = $script:CsDefaultRoot }
    if (-not $Store) { $Store = $script:CsDefaultStore }
    $c.Root = $Root.TrimEnd('\'); $c.Store = $Store.TrimEnd('\'); $c.Target = $Target; $c.Source = $Source; $c.Label = $label
    $c.Now = Get-CsNow $c.Store; $c.NowS = Format-CsT $c.Now; $c.NowMin = Format-CsMin $c.Now; $c.NowUtc = Format-CsUtc $c.Now

    $meName = ''; if ($Me) { $meName = ([regex]::Replace($Me, '\s+', ' ')).Trim() }
    if (-not $meName -and -not $entry.noMe) { Fail 'missing-me' 'give -Me "<session name>"' }

    # The switch is read before anything is opened, so with "global: OFF" a session call touches nothing.
    $c.Switch = Read-CsSwitch $c.Root
    if (-not $entry.house -and $c.Switch.Global -ne 'ON') { Fail 'store-off' 'the store is switched off (global): use the files' 2 }

    if (-not [IO.Directory]::Exists($c.Store)) { Fail 'store-missing' 'the -Store folder does not exist (the tool never creates it)' }
    if ($label -eq 'health') {
      # health must not create or migrate anything
      if (-not [IO.File]::Exists((Join-Path $c.Store 'cs.db'))) { Fail 'no-database' 'cs.db not found in the -Store folder' }
      $c.Db = New-Object CsDb((Join-Path $c.Store 'cs.db'), $false)
    } else {
      $c.Db = Open-CsDb $c.Store
    }

    if ($label -ne 'health') {
      $null = Read-CsRosterTable
      if ($label -eq 'roster sync') {
        # First run: the table is empty, so the caller is checked against the file it is about to load.
        $found = $null
        foreach ($r in (Read-CsRosterJson)) { if ($r.name -ieq $meName -and $r.active) { $found = $r } }
        if (-not $found) { Fail 'unknown-session' 'that -Me name is not an active entry of roster.json' }
        $c.Me = $found.name; $c.MeRow = $found
      } else {
        $row = Find-CsRoster $meName
        if (-not $row -or -not $row.active) { Fail 'unknown-session' 'that -Me name is not in the roster (names are in roster.json; run roster sync after editing it)' }
        $c.Me = $row.name; $c.MeRow = $row
      }
      if ($entry.house -and -not $entry.who -and ($script:CsHouseNames -notcontains $c.Me)) { Fail 'not-allowed' 'this verb is for Main and Review only' }
      if ($entry.who -and ($entry.who -notcontains $c.Me)) { Fail 'not-allowed' ('this verb is for: ' + ($entry.who -join ', ')) }
      $c.Mode = Get-CsMode $c.Switch $c.Me
      if (-not $entry.house) {
        if ($c.Mode -eq 'OFF') { Fail 'store-off' 'the store is switched off for this session: use the files' 2 }
        if ($entry.storeOnly -and $c.Mode -ne 'STORE') { Fail 'not-yet' 'store locks start at stage 4: keep using the lock files exactly as today' 2 }
      }
    }

    $c.In = @{}
    if ($entry.in) { if ($InData -is [hashtable]) { $c.In = $InData } else { $c.In = Read-CsInFile $InPath } }

    # $null = ... : a verb's output is what it passed to Say; anything it leaks to the pipeline is dropped.
    $null = & $entry.fn
    if ($c.Db.InTransaction) { $c.Db.Rollback(); Fail 'internal' 'a verb left its transaction open' }
    $null = Write-CsPending

    $first = 'OK ' + $label; if ($c.FirstLine) { $first = $c.FirstLine }
    $lines = New-Object System.Collections.Generic.List[string]
    $lines.Add($first); $lines.AddRange($script:CsOut)
    return @{ Code = $c.ExitCode; Lines = $lines.ToArray() }
  } catch {
    $e = $_.Exception
    while ($e -and -not ($e -is [CsFail]) -and -not ($e -is [CsDbException]) -and $e.InnerException) { $e = $e.InnerException }
    if ($c.Db) { try { $c.Db.Rollback() } catch { } }
    if ($e -is [CsFail]) { return @{ Code = $e.ExitCode; Lines = @('ERR ' + $e.Code + ' ' + (Get-CsInline $e.Message 300)) } }
    if (($e -is [CsDbException]) -and $e.IsBusy) { return @{ Code = 1; Lines = @('ERR busy the database was busy for more than 8 seconds: carry on with the files and try again at the next check') } }
    return @{ Code = 1; Lines = @('ERR exception ' + (Get-CsInline ($e.GetType().Name + ': ' + $e.Message) 300)) }
  } finally {
    if ($c.Db) { try { $c.Db.Dispose() } catch { } }
  }
}
