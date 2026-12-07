#!/usr/bin/env bash
# Run every plugin's eval suite with flags that leave no trace: nothing
# published to claude.ai, nothing written inside the repo, no baseline arm.
# Usage: scripts/run-evals.sh [plugin ...] [-- extra claude plugin eval flags]
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
out="${EVAL_OUT:-${TMPDIR:-/tmp}/evals-$(basename "$root")-$(date +%Y%m%d-%H%M%S)}"

plugins=()
while [[ $# -gt 0 && "$1" != "--" ]]; do plugins+=("$1"); shift; done
[[ "${1:-}" == "--" ]] && shift
if [[ ${#plugins[@]} -eq 0 ]]; then
  for d in "$root"/plugins/*/evals; do plugins+=("$(basename "$(dirname "$d")")"); done
fi

status=0
for p in "${plugins[@]}"; do
  dir="$root/plugins/$p"
  [[ -d "$dir/evals" ]] || { echo "skip $p: no evals/" >&2; continue; }
  echo "== $p"
  (cd "$dir" && claude plugin eval . --ablation none --no-publish --trust-plugin \
    --output-dir "$out/$p" --json "$out/$p.json" "$@") || status=1
done
echo "results: $out"
exit $status
