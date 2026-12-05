# Agent-doc ablation scorecard

Pre-registered rule: keep larger corpus only if median >= smaller median + 2.

- **T1_widget_desktop_blank**: A=6.0, B=7.0, C=7.0 → `discard_A_and_B_keep_C`
- **T2_map_asset_integrity**: A=6.0, B=7.0, C=7.0 → `discard_A_and_B_keep_C`

## Interpretation
Code probes already encode the task invariants. Extra markdown did not raise median by +2 when it failed to teach sandbox-home/widget facts (T1) and only partially duplicated hashes (T2).

Raw JSON: `scripts/agent-docs-ablation/scorecard.json`
