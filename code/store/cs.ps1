# CS store: the one command every session calls (contract: SPEC.md 1.1 in this folder; how to use: README.md).
#
#   powershell -NoProfile -ExecutionPolicy Bypass -File cs.ps1 <verb> [<action>] -Me "<session>" [-In "<json file>"] [-Store "<dir>"] [-Root "<dir>"]
#
# First output line is "OK <verb>" or "ERR <code> <message>". Exit code 0 = OK, 2 = store-off / not-yet
# (carry on with the files), 1 = fault. Windows PowerShell 5.1, ASCII only, nothing compiled to disk.
param(
  [Parameter(Position = 0)][string]$Verb,
  [Parameter(Position = 1)][string]$Action,
  [string]$Me,
  [string]$In,
  [string]$Store,
  [string]$Root,
  [string]$Target,      # deploy only: where the copy goes (default C:CSStore\bin)
  [string]$Source,      # deploy only: where the copy comes from (default <Root>\AUTO-REPLY\Store)
  [Parameter(ValueFromRemainingArguments = $true)]$Rest
)
$ErrorActionPreference = 'Stop'
$code = 1
$lines = @('ERR exception the tool could not start')
try {
  $script:CsHome = $PSScriptRoot
  # In-memory compile of the SQLite wrapper: allowed by the application-control policy; nothing is written by us.
  if (-not ('CsDb' -as [type])) { Add-Type -TypeDefinition ([IO.File]::ReadAllText((Join-Path $PSScriptRoot 'lib\db.cs'))) }
  . (Join-Path $PSScriptRoot 'lib\common.ps1')
  . (Join-Path $PSScriptRoot 'lib\verbs.ps1')
  . (Join-Path $PSScriptRoot 'lib\house.ps1')
  if ($Rest) { $lines = @('ERR bad-arguments unexpected extra arguments: content goes in the -In file, never on the command line') }
  else {
    $r = Invoke-CsCall -Verb $Verb -Action $Action -Me $Me -InPath $In -Store $Store -Root $Root -Target $Target -Source $Source
    $code = [int]$r.Code; $lines = $r.Lines
  }
} catch {
  $msg = [regex]::Replace([string]$_.Exception.Message, '[\x00-\x1F]+', ' ')
  if ($msg.Length -gt 300) { $msg = $msg.Substring(0, 300) }
  $lines = @('ERR exception ' + $msg); $code = 1
}
# Raw UTF-8 bytes (no BOM), "\n" line ends: the caller gets customer text exactly, whatever the console code page.
$bytes = (New-Object System.Text.UTF8Encoding($false)).GetBytes(($lines -join "`n") + "`n")
try { [Console]::OutputEncoding = New-Object System.Text.UTF8Encoding($false) } catch { }
$out = [Console]::OpenStandardOutput()
$out.Write($bytes, 0, $bytes.Length); $out.Flush()
exit $code
