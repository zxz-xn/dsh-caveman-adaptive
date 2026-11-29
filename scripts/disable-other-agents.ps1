<#
.SYNOPSIS
  Disable caveman in every agent EXCEPT DSH.
.DESCRIPTION
  Reversible. Files are backed up as <name>.bak-<stamp>; directories are renamed
  to *.disabled.
  Targets: Claude Code (settings/hooks/plugins), Codex (hooks.json/config.toml/caveman dir),
  shared ~/.agents/skills, and the global caveman defaultMode.
.PARAMETER DryRun
  Report without changing anything.
#>
[CmdletBinding()]
param([switch]$DryRun)

$ErrorActionPreference = 'Stop'
$stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
function Say($m) { Write-Host $m }
function Backup($p) { if (Test-Path $p) { if (-not $DryRun) { Copy-Item $p "$p.bak-$stamp" -Force }; Say "  backup  $p" } }
function Disable($p) {
    if (-not (Test-Path $p)) { return }
    if (Test-Path "$p.disabled") { Say "  skip    $p"; return }
    if (-not $DryRun) { Rename-Item $p (Split-Path -Leaf "$p.disabled") -Force }
    Say "  disable $p"
}
function FilterHooks($hooks) {
    $out = [ordered]@{}
    foreach ($ev in $hooks.PSObject.Properties.Name) {
        $keep = @($hooks.$ev) | Where-Object {
            $cmds = @($_.hooks) | ForEach-Object { [string]$_.command }
            -not ($cmds -match 'caveman')
        }
        if ($keep.Count -gt 0) { $out[$ev] = $keep }
    }
    return $out
}

# Claude Code
$claude = Join-Path $HOME '.claude'
$cs = Join-Path $claude 'settings.json'
if (Test-Path $cs) {
    Say '== Claude settings.json =='; Backup $cs
    if (-not $DryRun) {
        $j = Get-Content $cs -Raw | ConvertFrom-Json
        foreach ($grp in @('extraKnownMarketplaces','enabledPlugins')) {
            if ($j.PSObject.Properties.Name -contains $grp -and $j.$grp) {
                foreach ($k in @($j.$grp.PSObject.Properties.Name)) {
                    if ($k -match 'caveman') { $j.$grp.PSObject.Properties.Remove($k); Say "  removed $grp.$k" }
                }
            }
        }
        if ($j.hooks) { $j.hooks = [pscustomobject](FilterHooks $j.hooks); Say '  filtered hooks' }
        $j | ConvertTo-Json -Depth 64 | Set-Content $cs -Encoding UTF8
    }
}
foreach ($f in @((Join-Path $claude 'plugins\installed_plugins.json'), (Join-Path $claude 'plugins\known_marketplaces.json'))) {
    if (Test-Path $f) {
        Say "== $f =="; Backup $f
        if (-not $DryRun) {
            $j = Get-Content $f -Raw | ConvertFrom-Json
            $container = if ($j.plugins) { $j.plugins } else { $j }
            foreach ($k in @($container.PSObject.Properties.Name)) {
                if ($k -match 'caveman') { $container.PSObject.Properties.Remove($k) }
            }
            $j | ConvertTo-Json -Depth 32 | Set-Content $f -Encoding UTF8
        }
    }
}
Disable (Join-Path $claude 'hooks\caveman-statusline.ps1')
Disable (Join-Path $claude 'plugins\marketplaces\caveman')
Disable (Join-Path $claude 'plugins\cache\caveman')

# Codex
$codex = Join-Path $HOME '.codex'
$hj = Join-Path $codex 'hooks.json'
if (Test-Path $hj) {
    Say '== Codex hooks.json =='; Backup $hj
    if (-not $DryRun) {
        $j = Get-Content $hj -Raw | ConvertFrom-Json
        [pscustomobject]@{ hooks = [pscustomobject](FilterHooks $j.hooks) } | ConvertTo-Json -Depth 12 | Set-Content $hj -Encoding UTF8
    }
}
$ct = Join-Path $codex 'config.toml'
if (Test-Path $ct) {
    $t = Get-Content $ct -Raw
    $new = [regex]::Replace($t, '(?ms)^\[mcp_servers\.caveman\]\s*\r?\n(?:.*\r?\n)*?(?=^\[|\Z)', '')
    if ($new -ne $t) { Say '== Codex config.toml =='; Backup $ct; if (-not $DryRun) { [IO.File]::WriteAllText($ct, $new) }; Say '  removed [mcp_servers.caveman]' }
}
Disable (Join-Path $codex 'caveman')
Disable (Join-Path $codex '.caveman-codex-hooks-ownership.json')

# shared skill root
$shared = Join-Path $HOME '.agents\skills'
if (Test-Path $shared) {
    Say '== ~/.agents/skills =='
    Get-ChildItem $shared -Directory -ErrorAction SilentlyContinue |
        Where-Object { $_.Name -match '^(caveman|caveman-.*|megacave|ultracave|cavecrew)$' } |
        ForEach-Object { Disable $_.FullName }
}

# global default
$roaming = Join-Path $env:APPDATA 'caveman\config.json'
if (Test-Path $roaming) {
    Say '== global defaultMode =='; Backup $roaming
    if (-not $DryRun) {
        $j = Get-Content $roaming -Raw | ConvertFrom-Json
        $j | Add-Member -NotePropertyName defaultMode -NotePropertyValue 'off' -Force
        if ($j.PSObject.Properties.Name -contains 'reinforce') { $j.reinforce = $false }
        $j | ConvertTo-Json -Depth 8 | Set-Content $roaming -Encoding UTF8
        Say '  defaultMode -> off'
    }
}

Say ''
Say 'done. caveman is active in DSH only.'
