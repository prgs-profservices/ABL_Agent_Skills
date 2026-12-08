# Copyright © 2026 Progress Software Corporation and/or its subsidiaries or affiliates. All Rights Reserved.
# SPDX-License-Identifier: Apache-2.0

# Checks whether names are safe to use in ABL code, by compiling probes for them.
#
#   check-abl-names.ps1 -Name rowIndex,time,guid [-Dlc <path>]
#
# Exit code 0: every name is safe. 1: at least one is not. 2: invalid input.
# 3: the check itself did not complete.

param(
  [Parameter(Mandatory = $true)][string[]]$Name,
  [string]$Dlc = $env:DLC
)

$ErrorActionPreference = 'Stop'

function Stop-BadInput([string]$message) {
  [Console]::Error.WriteLine($message)
  exit 2
}

# powershell.exe -File passes "a,b" as one string, so split here.
$names = @($Name | ForEach-Object { $_ -split ',' } | ForEach-Object { $_.Trim() } | Where-Object { $_ })
if ($names.Count -eq 0) { Stop-BadInput "No names given." }
foreach ($item in $names) {
  if ($item -notmatch '^[A-Za-z][A-Za-z0-9_-]{0,31}$') {
    Stop-BadInput "Not a name this script checks (letter first, then letters, digits, _ or -, up to 32): $item"
  }
}

if (-not $Dlc) { Stop-BadInput "DLC is not set. Pass -Dlc <OpenEdge installation directory>." }
$progres = Join-Path $Dlc "bin\_progres.exe"
if (-not (Test-Path -LiteralPath $progres -PathType Leaf)) {
  Stop-BadInput "_progres.exe not found: $progres"
}

# The probes are written to a new folder of their own, which is removed afterwards.
$work = Join-Path ([System.IO.Path]::GetTempPath()) ("abl-names-" + [System.Guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Path $work | Out-Null

$env:DLC = $Dlc
Push-Location -LiteralPath $work
try {
  $output = @(& $progres -b -p (Join-Path $PSScriptRoot 'check-abl-names.p') -param ($names -join ','))
}
finally {
  Pop-Location
  Remove-Item -LiteralPath $work -Recurse -Force -ErrorAction SilentlyContinue
}
$output | ForEach-Object { Write-Output $_ }

# _progres can exit 0 when its work failed, so check the output itself.
if ($output -notcontains 'END-OF-CHECK' -or $output -match '^ERROR ') { exit 3 }
if ($output -match '^(REJECTED|SHADOWED) ') { exit 1 }
exit 0
