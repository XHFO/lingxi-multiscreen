#!/bin/bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
python3 "$ROOT/scripts/test-agent-context-governance.py"
python3 "$ROOT/scripts/agent-docs-ablation/run_ablation.py" >/dev/null
echo "PASS agent-context check + ablation refresh"
