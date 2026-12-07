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
  flags=(--ablation none --no-publish --trust-plugin --output-dir "$out/$p" --json "$out/$p.json")
  if grep -q '"dependencies"' "$dir/.claude-plugin/plugin.json" 2>/dev/null; then
    # A plugin whose dependencies are missing is not loaded at all, and a case
    # may list a sibling plugin in `plugins:` only when the eval target (the
    # containment root) is the repo, not the plugin.
    (cd "$root" && claude plugin eval . --eval-dir "plugins/$p/evals" "${flags[@]}" "$@") || status=1
  else
    (cd "$dir" && claude plugin eval . "${flags[@]}" "$@") || status=1
  fi
done
echo "results: $out"
exit $status
