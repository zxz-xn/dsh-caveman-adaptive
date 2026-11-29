# dsh-caveman-adaptive

Adaptive "caveman" voice skill for **DeepSeek Harness (DSH)**.

Default ON, no manual toggle. Each turn the model judges the request and picks one of three tiers:

- **N — full prose**: safety warnings, irreversible/destructive operations, formal or persisted text (emails, docs, commits, PR/issue), root-cause/architecture/teaching, ambiguous or order-sensitive requests, "write it properly/completely".
- **C — terse (default)**: everyday Q&A, status updates, code/command work, quick conclusions. Strip filler only.
- **X — ultra**: only when the user explicitly asks for "ultra / 极简".

Hard red lines in every tier: code, commands, paths, numbers and error strings stay verbatim; negations, conditions and units are never dropped; facts are never deleted, only wording.

Derived from [JuliusBrussee/caveman](https://github.com/JuliusBrussee/caveman) (Apache-2.0). See [NOTICE.md](NOTICE.md).

![Token savings per task type](assets/token-comparison.svg)

## Why this fork exists

Plain caveman compresses *everything*, including `sudo` hints, risk warnings, diagnostic steps and complexity reasoning. Measured on 6 task types (same model, same prompts, voice as the only variable):

| Task type | Token saving | Info kept |
|---|---:|---|
| Concept explanation (prose) | 85% | 4/7 facts |
| Step-by-step with commands | 70% | lost sudo / PID lookup / warnings |
| Code fix | 39% | intact (code verbatim) |
| Error troubleshooting | 66% | lost environment diagnostics |
| Short comparison | 68% | intact |
| Formal email | 23% | intact (must switch to full prose) |
| **Total** | **58%** | **~26% of supporting facts lost** |

The adaptive version routes those losses into tier N automatically, so the token saving comes from filler rather than from guardrails.

## Install (DSH)

Copy the skill files into `~/.dsh/skills/caveman/` and merge `agent-instructions/CAVEMAN-block.md` into `~/.dsh/AGENTS.md`:

```powershell
pwsh -File .\scripts\apply-adaptive.ps1
```

The script backs up `AGENTS.md`, replaces or appends the `<!-- CAVEMAN:BEGIN --> … <!-- CAVEMAN:END -->` block, and copies `SKILL.md` / `README.md`.

## Keep it DSH-only

If caveman hooks/plugins were also installed into other agents, remove them (reversible, timestamped backups):

```powershell
pwsh -File .\scripts\disable-other-agents.ps1
pwsh -File .\scripts\disable-other-agents.ps1 -DryRun   # preview
```

Covers Claude Code, Codex, the shared `~/.agents/skills` root, and the global caveman `defaultMode`.

Revert with:

```powershell
pwsh -File .\scripts\revert.ps1
```

## Layout

```
skills/caveman/SKILL.md              adaptive rules (LLM-facing)
skills/caveman/README.md             human-facing summary
agent-instructions/CAVEMAN-block.md  AGENTS.md block, default-on
docs/redesign.md                     design rationale and tier table
docs/benchmark.md                    on/off comparison numbers
assets/token-comparison.svg          per-task savings chart (GitHub renders SVG)
scripts/                             install / disable-elsewhere / revert
```

## License

Apache-2.0. Upstream skill text © Julius Brussee; modifications © zxz-xn. See [NOTICE.md](NOTICE.md).
