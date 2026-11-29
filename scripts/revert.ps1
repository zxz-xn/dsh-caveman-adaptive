<#
.SYNOPSIS
  Revert changes made by apply-adaptive.ps1 and disable-other-agents.ps1.
.DESCRIPTION
  Restores the newest *.bak-* copy for each backed-up file and renames *.disabled back.
.PARAMETER Stamp
  Optional backup stamp (yyyyMMdd-HHmmss). Defaults to newest.
#>
[CmdletBinding()]
param([string]$Stamp)

$ErrorActionPreference = 'Stop'

function RestoreNewest($p) {
    if (-not (Test-Path $p)) { return }
    $dir = Split-Path -Parent $p; $leaf = Split-Path -Leaf $p
    $c = if ($Stamp) { @(Get-ChildItem $dir -Filter "$leaf.bak-$Stamp" -ErrorAction SilentlyContinue) }
         else { @(Get-ChildItem $dir -Filter "$leaf.bak-*" -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending) }
    if ($c.Count -eq 0) { return }
    Copy-Item $c[0].FullName $p -Force
    Write-Host "  restored $p <- $($c[0].Name)"
}

function Enable($p) {
    $d = "$p.disabled"
    if (Test-Path $d) {
        if (Test-Path $p) { Write-Host "  skip $p (exists)"; return }
        Rename-Item $d (Split-Path -Leaf $p) -Force
        Write-Host "  re-enable $p"
    }
}

$claude = Join-Path $HOME '.claude'; $codex = Join-Path $HOME '.codex'
RestoreNewest (Join-Path $claude 'settings.json')
RestoreNewest (Join-Path $claude 'plugins\installed_plugins.json')
RestoreNewest (Join-Path $claude 'plugins\known_marketplaces.json')
RestoreNewest (Join-Path $codex 'hooks.json')
RestoreNewest (Join-Path $codex 'config.toml')
RestoreNewest (Join-Path $env:APPDATA 'caveman\config.json')

Enable (Join-Path $claude 'hooks\caveman-statusline.ps1')
Enable (Join-Path $claude 'plugins\marketplaces\caveman')
Enable (Join-Path $claude 'plugins\cache\caveman')
Enable (Join-Path $codex 'caveman')
Enable (Join-Path $codex '.caveman-codex-hooks-ownership.json')

$shared = Join-Path $HOME '.agents\skills'
if (Test-Path $shared) {
    Get-ChildItem $shared -Directory -Filter '*.disabled' -ErrorAction SilentlyContinue |
        ForEach-Object { Enable $_.FullName.Substring(0, $_.FullName.Length - '.disabled'.Length) }
}

Write-Host 'revert done. restart affected agents.'
