#!/usr/bin/env bash
# Run eval suites with flags that leave no trace: nothing published to
# claude.ai, nothing written inside the repo, no baseline arm.
# Exit 1 on failure, 2 for an uncovered target. Compare saved runs oldest first
# with python3 scripts/eval-summary.py <earlier.json> <later.json>.
# Usage: [EVAL_ENGINE=auto|codex|claude] scripts/run-evals.sh [target ...] [-- flags]
# Sessions use only their own CLI. In a plain shell auto picks Claude when both exist.
# Shared flags: --runs, --model, --judge-model, --threshold. No retry on another provider.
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
engine="${EVAL_ENGINE:-auto}"
session=""
if [[ -n "${CODEX_THREAD_ID:-}${CODEX_SESSION_ID:-}" ]]; then
  session=codex
fi
if [[ "${CLAUDECODE:-}" == 1 || -n "${CLAUDE_CODE_ENTRYPOINT:-}" ]]; then
  if [[ -n "$session" ]]; then
    echo "FAIL ambiguous session markers" >&2
    exit 1
  fi
  session=claude
fi
if [[ -n "$session" ]]; then
  if [[ "$engine" != auto && "$engine" != "$session" ]]; then
    echo "FAIL EVAL_ENGINE=$engine conflicts with the $session session" >&2
    exit 1
  fi
  engine="$session"
elif [[ "$engine" == auto ]]; then
  if command -v claude >/dev/null; then engine=claude; else engine=codex; fi
fi
if [[ "$engine" != codex && "$engine" != claude ]]; then
  echo "FAIL unknown EVAL_ENGINE: $engine" >&2
  exit 1
fi
echo "engine: $engine"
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
  flags=()
  [[ -n "$c" ]] && flags+=(--case "$c")
  printf '%s\n' "$model" > "$out/$label.model"
  echo "== $t"
  result=0
  if ! command -v "$engine" >/dev/null; then
    echo "FAIL $engine is not installed" >&2
    exit 1
  elif [[ "$engine" == codex ]]; then
    python3 "$root/scripts/codex-evals.py" "$suite" "$out/$label.json" \
      ${flags[@]+"${flags[@]}"} ${extra[@]+"${extra[@]}"} || result=1
  else
    dir="$root/plugins/$p"
    flags+=(--ablation none --no-publish --trust-plugin --output-dir "$out/$label" --json "$out/$label.json")
    if [[ "$p" == cross ]]; then
      dir="$root"
      flags+=(--eval-dir cross-evals)
    elif grep -q '"dependencies"' "$dir/.claude-plugin/plugin.json" 2>/dev/null; then
      dir="$root"
      flags+=(--eval-dir "plugins/$p/evals")
    fi
    (cd "$dir" && claude plugin eval . "${flags[@]}" ${extra[@]+"${extra[@]}"}) || result=1
  fi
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
