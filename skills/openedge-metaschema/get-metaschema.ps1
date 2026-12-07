# Copyright © 2026 Progress Software Corporation and/or its subsidiaries or affiliates. All Rights Reserved.
# SPDX-License-Identifier: Apache-2.0

# Runs get-metaschema.p against the databases listed in openedge-project.json.
#
#   get-metaschema.ps1 -Report database|areas|sequences|tables [-ProjectFile <path>] [-Dlc <path>] [-DryRun]
#   get-metaschema.ps1 -Report table -Table Customer,Order [...]

param(
  [Parameter(Mandatory = $true)][ValidateSet('database', 'areas', 'sequences', 'tables', 'table')][string]$Report,
  [string[]]$Table = @(),
  [string]$ProjectFile = "openedge-project.json",
  [string]$Dlc = $env:DLC,
  [switch]$DryRun
)

$ErrorActionPreference = 'Stop'
$Report = $Report.ToLowerInvariant()

# powershell.exe -File passes "a,b" as one string, so split here.
$tables = @($Table | ForEach-Object { $_ -split ',' } | ForEach-Object { $_.Trim() } | Where-Object { $_ })
foreach ($name in $tables) {
  if ($name -notmatch '^[A-Za-z][A-Za-z0-9_#$%&-]*$') {
    Write-Error "Not a valid table name: $name"
  }
}
if ($Report -eq 'table' -and $tables.Count -eq 0) { Write-Error "The table report needs -Table." }
if ($Report -ne 'table' -and $tables.Count -gt 0) { Write-Error "-Table is only used by the table report." }

if (-not (Test-Path -LiteralPath $ProjectFile -PathType Leaf)) {
  Write-Error "Project file not found: $ProjectFile"
}
$projectPath = (Resolve-Path -LiteralPath $ProjectFile).Path
$project = Get-Content -LiteralPath $projectPath -Raw | ConvertFrom-Json

# openedge-project.json is untrusted. Only connection parameters are accepted from it.
# Single-letter parameters are case-sensitive in OpenEdge (-p is the startup procedure,
# -P the password), so they are matched exactly. Longer ones are not.
$flags = @('-1', '-RO', '-ssl', '-nohostverify')
$exactCaseFlagsWithValue = @('-H', '-S', '-N', '-U', '-P')
$flagsWithValue = @('-db', '-ld', '-dt', '-pf', '-ct', '-sn')

$projectDir = Split-Path -Parent $projectPath

# Returns the accepted arguments. A -pf file is checked with the same rules, because
# OpenEdge reads every parameter in it. _progres runs in the project folder, so
# relative -pf paths are resolved from there.
function Get-ConnectArgs([string[]]$Tokens, [string]$Source, [string[]]$Seen) {
  $accepted = @()
  for ($i = 0; $i -lt $Tokens.Count; $i++) {
    $flag = $Tokens[$i]
    if ($flags -contains $flag) {
      $accepted += $flag
    }
    elseif (($exactCaseFlagsWithValue -ccontains $flag -or $flagsWithValue -contains $flag) -and ($i + 1) -lt $Tokens.Count) {
      $i++
      if ($flag -eq '-pf') { Test-ParameterFile $Tokens[$i] $Source $Seen }
      $accepted += $flag, $Tokens[$i]
    }
    else {
      Write-Error "$Source has a parameter that this script does not accept: $flag"
    }
  }
  return $accepted
}

function Test-ParameterFile([string]$Path, [string]$Source, [string[]]$Seen) {
  $full = if ([System.IO.Path]::IsPathRooted($Path)) { $Path } else { Join-Path $projectDir $Path }
  if (-not (Test-Path -LiteralPath $full -PathType Leaf)) {
    Write-Error "$Source names a parameter file that does not exist: $Path"
  }
  $full = (Resolve-Path -LiteralPath $full).Path
  if ($Seen -contains $full) { Write-Error "Parameter file $Path includes itself" }
  if ($Seen.Count -ge 5) { Write-Error "Parameter files are nested too deeply at $Path" }
  # A token starting with # begins a comment that runs to the end of the line.
  $tokens = @(Get-Content -LiteralPath $full | ForEach-Object {
      foreach ($match in [regex]::Matches($_, '"[^"]*"|\S+')) {
        if ($match.Value.StartsWith('#')) { break }
        $match.Value.Trim('"')
      }
    })
  $null = Get-ConnectArgs $tokens "Parameter file $Path" ($Seen + $full)
}

$connectArgs = @()
foreach ($connection in $project.dbConnections) {
  if (-not $connection.connect) { continue }
  $tokens = @([regex]::Matches($connection.connect, '"[^"]*"|\S+') | ForEach-Object { $_.Value.Trim('"') })
  $connectArgs += Get-ConnectArgs $tokens "Connection '$($connection.name)'" @()
}
if ($connectArgs.Count -eq 0) {
  Write-Error "No dbConnections with a 'connect' string in $projectPath"
}

if (-not $Dlc) { Write-Error "DLC is not set. Pass -Dlc <OpenEdge installation directory>." }
$progres = Join-Path $Dlc "bin\_progres.exe"
if (-not (Test-Path -LiteralPath $progres -PathType Leaf)) {
  Write-Error "_progres.exe not found: $progres"
}

$param = $Report
if ($tables.Count -gt 0) { $param = "$Report|$($tables -join ',')" }

# Our -b, -p and -param come last, so a parameter file cannot override them.
$runArgs = $connectArgs + @('-b', '-p', (Join-Path $PSScriptRoot 'get-metaschema.p'), '-param', $param)

# Show the command with passwords masked.
$shown = for ($i = 0; $i -lt $runArgs.Count; $i++) {
  if ($i -gt 0 -and $runArgs[$i - 1] -ceq '-P') { '********' }
  elseif ($runArgs[$i] -match '[\s|]') { '"' + $runArgs[$i] + '"' }
  else { $runArgs[$i] }
}
Write-Host "Command: $progres $($shown -join ' ')"
if ($DryRun) { exit 0 }

$env:DLC = $Dlc
# Relative database paths in the connect string are relative to the project folder.
Push-Location -LiteralPath $projectDir
try {
  $output = @(& $progres @runArgs)
}
finally {
  Pop-Location
}
$output | ForEach-Object { Write-Output $_ }

# _progres returns 0 even when a connection fails, so check the output itself.
if ($output -notcontains 'END-OF-REPORT' -or $output -match '^ERROR ') { exit 1 }
exit 0
