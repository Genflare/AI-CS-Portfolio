# CS store tests: helpers. ASCII only. No modules. Everything runs in a sandbox under %TEMP%\cs-store-test.
# The tool is always called the way a session calls it: a new powershell.exe process per call.

$script:TStoreSrc = Split-Path $PSScriptRoot -Parent
$script:TCs       = Join-Path $script:TStoreSrc 'cs.ps1'
$script:TFixtures = Join-Path $PSScriptRoot 'fixtures\root'
$script:TUtf8     = New-Object System.Text.UTF8Encoding($false)
$script:TPass = 0; $script:TFail = 0
$script:TFailed = New-Object System.Collections.ArrayList
$script:TExe = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'

$script:Mid    = [string][char]0x00B7
$script:Dot    = ' ' + $script:Mid + ' '
$script:Bullet = [string][char]0x2022
$script:Bar    = [string][char]0x00A6
$script:Brk    = ' ' + [char]0x23CE + ' '
$script:KeyEmoji = [char]::ConvertFromUtf32(0x1F511)
$script:WarnSign = [string][char]0x26A0
$script:Arrow  = [string][char]0x2192

if (-not ('CsDb' -as [type])) { Add-Type -TypeDefinition ([IO.File]::ReadAllText((Join-Path $script:TStoreSrc 'lib\db.cs'))) }

function Check([string]$Name, $Cond, [string]$Detail = '') {
  if ($Cond) { $script:TPass++; Write-Output ('PASS ' + $Name) }
  else {
    $script:TFail++; [void]$script:TFailed.Add($Name)
    $d = ''; if ($Detail) { $d = '  <<< ' + ($Detail -replace '\s+', ' ') ; if ($d.Length -gt 400) { $d = $d.Substring(0, 400) } }
    Write-Output ('FAIL ' + $Name + $d)
  }
}

# --- JSON writer for -In files. Non-ASCII and control characters go out as \uXXXX unless -Raw.
function ConvertTo-TJsonString([string]$s, [bool]$Raw) {
  $sb = New-Object System.Text.StringBuilder
  [void]$sb.Append('"')
  foreach ($ch in $s.ToCharArray()) {
    $n = [int]$ch
    if ($ch -eq '"') { [void]$sb.Append('\"') }
    elseif ($ch -eq '\') { [void]$sb.Append('\\') }
    elseif ($n -lt 32 -or ($n -gt 126 -and -not $Raw)) { [void]$sb.Append('\u' + $n.ToString('x4')) }
    else { [void]$sb.Append($ch) }
  }
  [void]$sb.Append('"')
  return $sb.ToString()
}

function ConvertTo-TJson($v, [bool]$Raw = $false) {
  if ($null -eq $v) { return 'null' }
  if ($v -is [bool]) { if ($v) { return 'true' } else { return 'false' } }
  if ($v -is [int] -or $v -is [long]) { return [string]$v }
  if ($v -is [string]) { return (ConvertTo-TJsonString $v $Raw) }
  if ($v -is [System.Collections.IDictionary]) {
    $parts = @(); foreach ($k in $v.Keys) { $parts += ((ConvertTo-TJsonString ([string]$k) $Raw) + ':' + (ConvertTo-TJson $v[$k] $Raw)) }
    return '{' + ($parts -join ',') + '}'
  }
  if ($v -is [System.Collections.IEnumerable]) {
    $parts = @(); foreach ($x in $v) { $parts += (ConvertTo-TJson $x $Raw) }
    return '[' + ($parts -join ',') + ']'
  }
  return (ConvertTo-TJsonString ([string]$v) $Raw)
}

function Write-TFile([string]$Path, [string]$Text) {
  $dir = [IO.Path]::GetDirectoryName($Path)
  if (-not [IO.Directory]::Exists($dir)) { [void][IO.Directory]::CreateDirectory($dir) }
  [IO.File]::WriteAllText($Path, $Text, $script:TUtf8)
}
function Add-TFile([string]$Path, [string]$Text) { [IO.File]::AppendAllText($Path, $Text, $script:TUtf8) }
function Read-TBytes([string]$Path) { return ,[IO.File]::ReadAllBytes($Path) }
function Read-TText([string]$Path) { return $script:TUtf8.GetString([IO.File]::ReadAllBytes($Path)) }
function Get-TLastLine([string]$Path) { $l = @((Read-TText $Path).Split([char]10) | Where-Object { $_ -ne '' }); return $l[$l.Count - 1] }
function Test-TStartsWith([byte[]]$All, [byte[]]$Prefix) {
  if ($All.Length -lt $Prefix.Length) { return $false }
  return ([Convert]::ToBase64String($All, 0, $Prefix.Length) -ceq [Convert]::ToBase64String($Prefix))
}
function Get-TTail([byte[]]$All, [int]$From) { return $script:TUtf8.GetString($All, $From, $All.Length - $From) }

$script:TRoster = @(
  @{ name = 'Staff A'; kind = 'persona'; staff = 'Staff A'; brand = 'DemoBrand'; folder = 'Customer Service\Staff A'; session_id = 'local_test-0001'; log_file = 'run-log.md'; log_order = 'append'; cover = ''; active = $true },
  @{ name = 'Staff B'; kind = 'persona'; staff = 'Staff B'; brand = 'DemoBrand'; folder = 'Customer Service\Staff B'; session_id = 'local_test-0002'; log_file = 'run-log.md'; log_order = 'append'; cover = 'Staff A'; active = $true },
  @{ name = 'Staff C'; kind = 'persona'; staff = 'Staff C'; brand = 'DemoBrand'; folder = 'Customer Service\Staff C'; session_id = 'local_test-0003'; log_file = 'run-log.md'; log_order = 'append'; cover = ''; active = $true },
  @{ name = 'Staff D'; kind = 'persona'; staff = 'Staff D'; brand = 'DemoBrand'; folder = 'Customer Service\Staff D'; session_id = 'local_test-0004'; log_file = 'run-log.md'; log_order = 'append'; cover = 'Staff C'; active = $true },
  @{ name = 'Skincare'; kind = 'persona'; staff = 'Skincare'; brand = 'DemoSkin'; folder = 'Customer Service - Skincare Brand\Skincare'; session_id = 'local_test-0005'; log_file = 'run-log.md'; log_order = 'append'; cover = 'Staff D'; active = $true },
  @{ name = 'WhatsApp check'; kind = 'support'; staff = ''; brand = 'DemoBrand'; folder = 'Customer Service\_Shared\checks'; session_id = 'local_test-0006'; log_file = 'check-log.md'; log_order = 'prepend'; cover = ''; active = $true },
  @{ name = 'Main'; kind = 'coordinator'; staff = ''; brand = ''; folder = ''; session_id = 'local_test-0007'; log_file = ''; log_order = 'append'; cover = ''; active = $true },
  @{ name = 'Weekly report'; kind = 'report'; staff = ''; brand = ''; folder = 'AUTO-REPLY\Weekly Report'; session_id = 'local_test-0008'; log_file = ''; log_order = 'append'; cover = ''; active = $true },
  @{ name = 'Important questions'; kind = 'report'; staff = ''; brand = ''; folder = 'AUTO-REPLY\Important Questions'; session_id = 'local_test-0009'; log_file = ''; log_order = 'append'; cover = ''; active = $true },
  @{ name = 'Token report'; kind = 'report'; staff = ''; brand = ''; folder = ''; session_id = 'local_test-0010'; log_file = ''; log_order = 'append'; cover = ''; active = $true },
  @{ name = 'Review'; kind = 'review'; staff = ''; brand = ''; folder = ''; session_id = 'local_test-0011'; log_file = ''; log_order = 'append'; cover = ''; active = $true },
  @{ name = 'Retired'; kind = 'persona'; staff = ''; brand = ''; folder = ''; session_id = 'local_test-0012'; log_file = ''; log_order = 'append'; cover = ''; active = $false }
)

function Set-TSwitch($sb, [string]$Global, [hashtable]$Modes) {
  $t = "global: $Global`n"
  if ($Modes) { foreach ($k in $Modes.Keys) { $t += ($k + ': ' + $Modes[$k] + "`n") } }
  Write-TFile (Join-Path $sb.Root 'AUTO-REPLY\Store\STORE-STATUS.md') $t
}

function ConvertTo-TCrlf([string]$Path) { $t = Read-TText $Path; Write-TFile $Path (($t -replace "`r`n", "`n") -replace "`n", "`r`n") }

# A fresh sandbox: a made-up company folder (-Root) and an empty store folder (-Store).
function New-Sandbox([string]$Name, [hashtable]$Modes, [string]$Global = 'ON', [string]$Now = '2026-12-07 11:10:00') {
  $base = Join-Path $script:TBase $Name
  if (-not $base.StartsWith($env:TEMP, [StringComparison]::OrdinalIgnoreCase) -or $base -match 'CSStore|OneDrive') { throw "refusing to build a sandbox outside TEMP: $base" }
  $root = Join-Path $base 'root'; $store = Join-Path $base 'store'
  [void][IO.Directory]::CreateDirectory($root); [void][IO.Directory]::CreateDirectory($store)
  Copy-Item -Path (Join-Path $script:TFixtures '*') -Destination $root -Recurse -Force
  $sb = @{ Name = $Name; Base = $base; Root = $root; Store = $store; Now = $Now; InDir = (Join-Path $base 'store-in') }
  [void][IO.Directory]::CreateDirectory($sb.InDir)
  foreach ($n in @('FLOW.md', 'HOUSE-RULES.md', 'VOICE.md')) { Write-TFile (Join-Path $root "AUTO-REPLY\$n") "# $n (test fixture)`n`nmade-up rule text, version 1`n" }
  Write-TFile (Join-Path $root 'AUTO-REPLY\Weekly Report\report-lock.md') "free since 19:31:02`n"
  Write-TFile (Join-Path $root 'Customer Service\CLAUDE.md') "# brand rules (test fixture)`n"
  Write-TFile (Join-Path $root 'Customer Service - Skincare Brand\CLAUDE.md') "# brand rules (test fixture)`n"
  foreach ($p in @('Customer Service\Staff A', 'Customer Service\Staff B', 'Customer Service\Staff C', 'Customer Service\Staff D', 'Customer Service - Skincare Brand\Skincare')) {
    $who = Split-Path $p -Leaf
    Write-TFile (Join-Path $root "$p\CLAUDE.md") "# $who persona rules (test fixture)`n"
    foreach ($f in @('claims.md', 'auto-replies.md', 'approvals.md', 'follow-ups.md', 'run-log.md', 'important-questions.md')) {
      $fp = Join-Path $root "$p\$f"
      if (-not (Test-Path -LiteralPath $fp)) { Write-TFile $fp "# ${who}: $f (test fixture)`n`nmade-up header line`n`n" }
    }
  }
  Write-TFile (Join-Path $root 'Customer Service - Skincare Brand\Skincare\browser-lock.md') "free since 10:30:46`n"
  # the real files are a mix of CRLF and LF: imitate that
  foreach ($f in @('Customer Service\Staff D\claims.md', 'Customer Service\Staff D\auto-replies.md', 'Customer Service\Staff D\run-log.md', 'Customer Service\_Shared\checks\assignments.md')) { ConvertTo-TCrlf (Join-Path $root $f) }
  Write-TFile (Join-Path $root 'AUTO-REPLY\Store\roster.json') (ConvertTo-TJson $script:TRoster)
  Set-TSwitch $sb $Global $Modes
  $r = Invoke-Cs $sb 'roster sync' -Me 'Main'
  if ($r.Code -ne 0) { throw ('sandbox roster sync failed: ' + $r.Out) }
  return $sb
}

function Get-TArgLine($sb, [string]$VerbLine, [string]$Me, [string]$InPath, [string]$Extra) {
  $a = $VerbLine
  if ($Me) { $a += ' -Me "' + $Me + '"' }
  if ($InPath) { $a += ' -In "' + $InPath + '"' }
  $a += ' -Store "' + $sb.Store + '" -Root "' + $sb.Root + '"'
  if ($Extra) { $a += ' ' + $Extra }
  return $a
}

function Start-TProc([string]$File, [string]$ArgLine, [string]$Now) {
  $psi = New-Object System.Diagnostics.ProcessStartInfo
  $psi.FileName = $script:TExe
  $psi.Arguments = '-NoProfile -ExecutionPolicy Bypass -File "' + $File + '" ' + $ArgLine
  $psi.UseShellExecute = $false; $psi.CreateNoWindow = $true
  $psi.RedirectStandardOutput = $true; $psi.RedirectStandardError = $true
  $psi.StandardOutputEncoding = $script:TUtf8; $psi.StandardErrorEncoding = $script:TUtf8
  if ($Now) { $psi.EnvironmentVariables['CS_NOW'] = $Now } elseif ($psi.EnvironmentVariables.ContainsKey('CS_NOW')) { $psi.EnvironmentVariables.Remove('CS_NOW') }
  $p = New-Object System.Diagnostics.Process
  $p.StartInfo = $psi
  $sw = [Diagnostics.Stopwatch]::StartNew()
  [void]$p.Start()
  return @{ P = $p; Out = $p.StandardOutput.ReadToEndAsync(); Err = $p.StandardError.ReadToEndAsync(); Sw = $sw }
}

function Wait-TProc($h) {
  $h.P.WaitForExit()
  $h.Sw.Stop()
  $out = $h.Out.Result; $err = $h.Err.Result
  $code = $h.P.ExitCode
  $h.P.Dispose()
  $lines = @($out.Split([char]10) | ForEach-Object { $_.TrimEnd("`r") })
  if ($lines.Count -gt 0 -and $lines[$lines.Count - 1] -eq '') { if ($lines.Count -eq 1) { $lines = @() } else { $lines = $lines[0..($lines.Count - 2)] } }
  $first = ''; if ($lines.Count -gt 0) { $first = $lines[0] }
  return @{ Code = $code; Out = $out; Err = $err; Lines = $lines; First = $first; Ms = $h.Sw.ElapsedMilliseconds }
}

# Writes the -In file the way a session would (its own store-in folder) and returns the path.
function New-TInFile($sb, $In, [bool]$RawUtf8 = $false, [bool]$Bom = $false) {
  $path = Join-Path $sb.InDir ('in-' + [Guid]::NewGuid().ToString('N').Substring(0, 10) + '.json')
  $json = $In; if (-not ($In -is [string])) { $json = ConvertTo-TJson $In $RawUtf8 }
  if ($Bom) { [IO.File]::WriteAllText($path, $json, (New-Object System.Text.UTF8Encoding($true))) } else { [IO.File]::WriteAllText($path, $json, $script:TUtf8) }
  return $path
}

function Start-Cs($sb, [string]$VerbLine, [string]$Me, $In, [string]$Now, [string]$Extra, [bool]$RawUtf8 = $false, [bool]$Bom = $false) {
  $inPath = $null
  if ($null -ne $In) { $inPath = New-TInFile $sb $In $RawUtf8 $Bom }
  if (-not $Now) { $Now = $sb.Now }
  $h = Start-TProc $script:TCs (Get-TArgLine $sb $VerbLine $Me $inPath $Extra) $Now
  $h.InPath = $inPath
  return $h
}

function Invoke-Cs($sb, [string]$VerbLine, [string]$Me, $In, [string]$Now, [string]$Extra, [switch]$RawUtf8, [switch]$Bom) {
  $h = Start-Cs $sb $VerbLine $Me $In $Now $Extra ([bool]$RawUtf8) ([bool]$Bom)
  $r = Wait-TProc $h
  $r.InPath = $h.InPath
  return $r
}

# value of a "key: value" output line
function Get-TVal($r, [string]$Key) {
  foreach ($l in $r.Lines) { if ($l.StartsWith($Key + ': ')) { return $l.Substring($Key.Length + 2) } }
  return $null
}
function Test-TLine($r, [string]$Exact) { return (@($r.Lines) -ccontains $Exact) }
function Test-TMatch($r, [string]$Pattern) { foreach ($l in $r.Lines) { if ($l -cmatch $Pattern) { return $true } }; return $false }

function Invoke-TSql($sb, [string]$Sql, $Params = $null) {
  $db = New-Object CsDb((Join-Path $sb.Store 'cs.db'), $false)
  try { return ,$db.Query($Sql, $Params) } finally { $db.Dispose() }
}
function Get-TScalar($sb, [string]$Sql, $Params = $null) {
  $db = New-Object CsDb((Join-Path $sb.Store 'cs.db'), $false)
  try { return $db.Scalar($Sql, $Params) } finally { $db.Dispose() }
}

function Add-TMinutes([string]$T, [double]$Minutes) {
  return ([DateTime]::ParseExact($T, 'yyyy-MM-dd HH:mm:ss', [Globalization.CultureInfo]::InvariantCulture)).AddMinutes($Minutes).ToString('yyyy-MM-dd HH:mm:ss', [Globalization.CultureInfo]::InvariantCulture)
}
