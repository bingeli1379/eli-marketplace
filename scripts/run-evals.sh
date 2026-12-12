#!/usr/bin/env bash
# Run eval suites with flags that leave no trace: nothing published to
# claude.ai, nothing written inside the repo, no baseline arm.
# Exit 1 on failure, 2 for an uncovered target. Compare saved runs oldest first
# with python3 scripts/eval-summary.py <earlier.json> <later.json>.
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

if [[ ${#targets[@]} -eq 0 ]]; then
  echo "UNCOVERED no suites" >&2
  exit 2
fi

extra=("$@")
model=default
for ((i=0; i<$#; i++)); do
  case "${extra[i]}" in
    --model) model="${extra[i+1]:?missing model}" ;;
    --model=*) model="${extra[i]#*=}" ;;
  esac
done
[[ "$out" == /* ]] || out="$PWD/$out"
status=0
for t in "${targets[@]}"; do
  p="${t%%/*}"
  c=""; [[ "$t" == */* ]] && c="${t#*/}"
  if [[ "$p" == cross ]]; then
    suite="$root/cross-evals"
  else
    suite="$root/plugins/$p/evals"
  fi
  if [[ ! "$t" =~ ^[a-zA-Z0-9._-]+(/[a-zA-Z0-9._-]+)?$ || "$p" == .. || "$c" == .. ]] ||
     ! compgen -G "$suite/${c:-*}/prompt.md" >/dev/null; then
    echo "UNCOVERED $t" >&2
    if [[ $status == 0 ]]; then status=2; fi
    continue
  fi
  mkdir -p "$out"
  label="${t//\//-}"
  if [[ -e "$out/$label.json" ]]; then
    echo "FAIL report already exists: $out/$label.json" >&2
    status=1
    continue
  fi
  flags=(--ablation none --no-publish --trust-plugin --output-dir "$out/$label" --json "$out/$label.json")
  [[ -n "$c" ]] && flags+=(--case "$c")
  printf '%s\n' "$model" > "$out/$label.model"
  echo "== $t"
  dir="$root/plugins/$p"
  if [[ "$p" == cross ]]; then
    dir="$root"
    flags+=(--eval-dir cross-evals)
  elif grep -q '"dependencies"' "$dir/.claude-plugin/plugin.json" 2>/dev/null; then
    dir="$root"
    flags+=(--eval-dir "plugins/$p/evals")
  fi
  result=0
  (cd "$dir" && claude plugin eval . "${flags[@]}" ${extra[@]+"${extra[@]}"}) || result=1
  if [[ ! -s "$out/$label.json" ]]; then
    result=1
  else
    python3 "$root/scripts/eval-summary.py" "$out/$label.json" || result=$?
  fi
  if [[ $result == 0 ]]; then
    echo "PASS $t"
  elif [[ $result == 2 ]]; then
    if [[ $status == 0 ]]; then status=2; fi
  else
    echo "FAIL $t" >&2
    status=1
  fi
done
echo "results: $out"
exit $status
