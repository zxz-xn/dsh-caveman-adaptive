<#
.SYNOPSIS
  Install the adaptive caveman skill into DeepSeek Harness (DSH).
.DESCRIPTION
  Copies skills/caveman/* into $DshHome\skills\caveman and merges the CAVEMAN block
  into AGENTS.md. Idempotent; backs up AGENTS.md before writing.
#>
[CmdletBinding()]
param([string]$DshHome = $(if ($env:DSH_HOME) { $env:DSH_HOME } else { Join-Path $HOME '.dsh' }))

$ErrorActionPreference = 'Stop'
$repo = Split-Path -Parent $PSScriptRoot
$srcDir = Join-Path $repo 'skills\caveman'
$blockFile = Join-Path $repo 'agent-instructions\CAVEMAN-block.md'

foreach ($f in @((Join-Path $srcDir 'SKILL.md'), (Join-Path $srcDir 'README.md'), $blockFile)) {
    if (-not (Test-Path $f)) { throw "missing: $f" }
}
if (-not (Test-Path $DshHome)) { throw "DSH home not found: $DshHome" }

$dst = Join-Path $DshHome 'skills\caveman'
New-Item -ItemType Directory -Force -Path $dst | Out-Null
Copy-Item (Join-Path $srcDir 'SKILL.md')  (Join-Path $dst 'SKILL.md')  -Force
Copy-Item (Join-Path $srcDir 'README.md') (Join-Path $dst 'README.md') -Force
Write-Host "skill -> $dst"

$agents = Join-Path $DshHome 'AGENTS.md'
$block = (Get-Content $blockFile -Raw).TrimEnd()

if (Test-Path $agents) {
    $stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
    Copy-Item $agents "$agents.bak-$stamp" -Force
    Write-Host "backup -> $agents.bak-$stamp"
    $text = Get-Content $agents -Raw
    $pattern = '(?s)<!--\s*CAVEMAN:BEGIN\s*-->.*?<!--\s*CAVEMAN:END\s*-->'
    if ($text -match $pattern) {
        $new = [regex]::Replace($text, $pattern, $block, 1)
        Write-Host 'replaced CAVEMAN block'
    } else {
        $new = $text.TrimEnd() + "`r`n`r`n" + $block + "`r`n"
        Write-Host 'appended CAVEMAN block'
    }
    [IO.File]::WriteAllText($agents, $new)
} else {
    [IO.File]::WriteAllText($agents, $block + "`r`n")
    Write-Host "created -> $agents"
}

Write-Host 'done. restart or reload AGENTS.md to take effect.'
