# Watchdog (owner OK 2026-12-02, OR-2026-12-02-C). Run by main every 30 minutes.
# Prints how long since each check last wrote its log, and any NEW "Sign-in needed" lines
# (the lines that carry the key emoji, U+1F511).
# Read-only on the logs; writes only its own state file next to this script.
# Keep this file ASCII-only: it has no BOM, and Windows PowerShell 5.1 would misread other characters.
#
# Output lines (main's cron prompt relies on these):
#   ok|STALE <name> last write <n> min ago      STALE = 65 minutes or more
#   MISSING  <name>                             the log file is not there
#   UNREAD   <name> :: <reason>                 the log exists but could not be read this time
#   NEWKEY <name> :: <line>                     a sign-in line not reported before
#
# State per log: how many sign-in lines were reported and the text of the last one. If the log
# was condensed or trimmed, the last reported line is looked up again, so a new sign-in line is
# never hidden, even one added in the same edit that shortened the log. If that line is gone
# too, every sign-in line still in the log is shown (an extra alert beats a missed one).
# A missing or unreadable log keeps its old state, and one locked log never stops the run.

$base = '<OneDrive>'
$logs = [ordered]@{
  'Staff A'        = "$base\Customer Service\Staff A\run-log.md"
  'Staff B'        = "$base\Customer Service\Staff B\run-log.md"
  'Staff C'         = "$base\Customer Service\Staff C\run-log.md"
  'Staff D'       = "$base\Customer Service\Staff D\run-log.md"
  'Skincare'            = "$base\Customer Service - Skincare Brand\Skincare\run-log.md"
  'WhatsApp check' = "$base\Customer Service\_Shared\checks\check-log.md"
}
$staleMinutes = 65

$stateFile = Join-Path $PSScriptRoot 'state.json'
$state = @{}
if (Test-Path -LiteralPath $stateFile) {
  try {
    (Get-Content -LiteralPath $stateFile -Raw -Encoding UTF8 | ConvertFrom-Json).psobject.Properties | ForEach-Object {
      $v = $_.Value
      # Older state files stored only the count.
      if ($v -is [ValueType]) { $state[$_.Name] = @{ count = [int]$v; last = $null } }
      else { $state[$_.Name] = @{ count = [int]$v.count; last = [string]$v.last } }
    }
  } catch {}
}

function Get-ShortLine([string]$line) {
  $t = $line.Trim() -replace '\s+', ' '
  $t.Substring(0, [Math]::Min(200, $t.Length))
}

$key = [char]::ConvertFromUtf32(0x1F511)
$now = Get-Date
$newState = @{}
foreach ($name in $logs.Keys) {
  $path = $logs[$name]
  if ($state.ContainsKey($name)) { $newState[$name] = $state[$name] }   # kept if this log can't be read
  if (-not (Test-Path -LiteralPath $path)) { "MISSING  $name"; continue }
  try {
    $mins = [int][Math]::Floor(($now - (Get-Item -LiteralPath $path -ErrorAction Stop).LastWriteTime).TotalMinutes)
    $flag = if ($mins -ge $staleMinutes) { 'STALE' } else { 'ok' }
    "{0,-6} {1,-15} last write {2} min ago" -f $flag, $name, $mins
    $lines = @(Select-String -LiteralPath $path -Pattern $key -SimpleMatch -Encoding UTF8 -ErrorAction Stop |
      Where-Object { $_.Line -match 'Sign-in needed' } | ForEach-Object { Get-ShortLine $_.Line })
  } catch {
    "UNREAD   $name :: " + ($_.Exception.Message -replace '\s+', ' ')
    continue
  }

  # Where do the unreported lines start?
  $start = 0
  if ($state.ContainsKey($name)) {
    $seen = $state[$name].count; $last = $state[$name].last
    if (-not $last) { $start = [Math]::Min($seen, $lines.Count) }                                         # old state format
    elseif ($seen -gt 0 -and $seen -le $lines.Count -and $lines[$seen - 1] -eq $last) { $start = $seen } # the log only grew
    else {                                                                                                # the log was rewritten
      $start = 0
      for ($i = $lines.Count - 1; $i -ge 0; $i--) { if ($lines[$i] -eq $last) { $start = $i + 1; break } }
    }
  }
  for ($i = $start; $i -lt $lines.Count; $i++) { "NEWKEY $name :: " + $lines[$i] }

  $newState[$name] = @{ count = $lines.Count; last = $(if ($lines.Count) { $lines[-1] } else { $null }) }
}
$newState | ConvertTo-Json -Depth 3 | Set-Content -LiteralPath $stateFile -Encoding UTF8
