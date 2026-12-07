#!/usr/bin/env bash
# Run eval suites with flags that leave no trace: nothing published to
# claude.ai, nothing written inside the repo, no baseline arm.
# Usage: scripts/run-evals.sh [target ...] [-- extra claude plugin eval flags]
#   target: <plugin> (its whole suite), <plugin>/<case> (one case),
#           cross or cross/<case> (the repo-level cross-evals/ suite of cases that
#           load several plugins). No target runs every suite.
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
out="${EVAL_OUT:-${TMPDIR:-/tmp}/evals-$(basename "$root")-$(date +%Y%m%d-%H%M%S)}"

targets=()
while [[ $# -gt 0 && "$1" != "--" ]]; do targets+=("$1"); shift; done
[[ "${1:-}" == "--" ]] && shift
if [[ ${#targets[@]} -eq 0 ]]; then
  for d in "$root"/plugins/*/evals; do
    [[ -d "$d" ]] && targets+=("$(basename "$(dirname "$d")")")
  done
  [[ -d "$root/cross-evals" ]] && targets+=(cross)
fi

status=0
for t in "${targets[@]}"; do
  p="${t%%/*}"
  c=""; [[ "$t" == */* ]] && c="${t#*/}"
  label="${t//\//-}"
  flags=(--ablation none --no-publish --trust-plugin --output-dir "$out/$label" --json "$out/$label.json")
  [[ -n "$c" ]] && flags+=(--case "$c")
  extra=("$@")
  if [[ "$p" == cross ]]; then
    [[ -d "$root/cross-evals" ]] || { echo "skip cross: no cross-evals/" >&2; continue; }
    echo "== $t"
    # Cross-plugin cases name every plugin they load in `plugins:`, which may
    # only point under the eval target, so the repo is the target.
    (cd "$root" && claude plugin eval . --eval-dir cross-evals "${flags[@]}" ${extra[@]+"${extra[@]}"}) || status=1
    continue
  fi
  dir="$root/plugins/$p"
  [[ -d "$dir/evals" ]] || { echo "skip $p: no evals/" >&2; continue; }
  echo "== $t"
  if grep -q '"dependencies"' "$dir/.claude-plugin/plugin.json" 2>/dev/null; then
    # A plugin whose dependencies are missing is not loaded at all, and a case
    # may list a sibling plugin in `plugins:` only when the eval target (the
    # containment root) is the repo, not the plugin.
    (cd "$root" && claude plugin eval . --eval-dir "plugins/$p/evals" "${flags[@]}" ${extra[@]+"${extra[@]}"}) || status=1
  else
    (cd "$dir" && claude plugin eval . "${flags[@]}" ${extra[@]+"${extra[@]}"}) || status=1
  fi
done
echo "results: $out"
exit $status
