# Auto-revive check (owner OK 2026-12-07). Read-only: prints minutes since each check last wrote its log.
# Used by the app scheduled task "cs-auto-revive". 65+ minutes = STALE.
$base = '<OneDrive>'
$logs = [ordered]@{
  '<session:staff-a>|CS - Staff A'   = "$base\Customer Service\Staff A\run-log.md"
  '<session:staff-b>|CS - Staff B'   = "$base\Customer Service\Staff B\run-log.md"
  '<session:staff-c>|CS - Staff C'    = "$base\Customer Service\Staff C\run-log.md"
  '<session:staff-d>|CS - Staff D'  = "$base\Customer Service\Staff D\run-log.md"
  '<session:skincare>|Skincare'      = "$base\Customer Service - Skincare Brand\Skincare\run-log.md"
  '<session:whatsapp-check>|WhatsApp check' = "$base\Customer Service\_Shared\checks\check-log.md"
}
$now = Get-Date
"boot: " + (Get-CimInstance Win32_OperatingSystem).LastBootUpTime.ToString('yyyy-MM-dd HH:mm')
foreach ($k in $logs.Keys) {
  $p = $logs[$k]
  if (-not (Test-Path $p)) { "MISSING $k"; continue }
  $m = [int][Math]::Floor(($now - (Get-Item $p).LastWriteTime).TotalMinutes)
  $f = if ($m -ge 65) { 'STALE' } else { 'ok' }
  "{0} {1} {2}min" -f $f, $k, $m
}
$st = Join-Path $PSScriptRoot 'revive-state.json'
if (Test-Path $st) { "last-woken: " + (Get-Content $st -Raw) } else { "last-woken: {}" }
