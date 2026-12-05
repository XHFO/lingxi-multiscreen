# Docs index

Agent-facing prose is intentionally thin. Enforced product invariants live in:

- `scripts/test-agent-context-governance.py`
- existing smoke / contract tests under `Tests/` and `Tools/`
- packaging checks in `scripts/make-app.sh`

Historical changelogs and release notes are under `docs/history/` and are **not** default agent context.

Load a doc below only when the task is about that product surface:

| Doc | When to open |
| --- | --- |
| `AI_MAC_SCREEN_EXPERIMENT.md` | AI Mac 240 experiment packaging isolation |
| `CLOUDFLARE-ANALYTICS.md` | Cloudflare token/setup product copy |
| `CLOUDFLARE-WORLD-MAP.md` | map data provenance (hashes also in code) |
| `DEEPSEEK-USAGE.md` | DeepSeek display口径 product copy |
| `I18N_PICO_ALIGNMENT.md` | Mac↔Pico string key inventory |
| `PICO-DATA-BOARD-DEV71.md` | semantic board delivery notes |
| `PICO-DESKTOP-CONSOLE.md` | desktop console pairing notes |
| `READ-PICO-MANAGER.md` | Pico manager feature map |
| `liquid-glass-rendering.md` | glass export constraints (also smoke-tested) |

Do not recreate AGENTS.md / skills / cursor rules that restate tests.
