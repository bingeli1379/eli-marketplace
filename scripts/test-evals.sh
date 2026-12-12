#!/usr/bin/env bash
# Exercise the actual runner and selector against an isolated repository, offline.
set -euo pipefail
work="$(mktemp -d)"; trap 'rm -rf "$work"' EXIT
mkdir -p "$work/scripts"
cp "$(dirname "$0")"/{run-evals.sh,affected-evals.sh,eval-summary.py} "$work/scripts/"
cd "$work"
git init -q -b test
mkdir -p plugins/example/{evals/check,skills/known,.claude-plugin} plugins/empty
echo '{}' > plugins/example/.claude-plugin/plugin.json
echo 'description: "Guards known › evidence"' > plugins/example/evals/check/prompt.md
printf '%s\n' --- 'name: known' --- > plugins/example/skills/known/SKILL.md
cat > claude <<'STUB'
#!/usr/bin/env bash
while [[ $1 != --json ]]; do shift || exit 1; done
case "$MODE" in
  fail) exit 1 ;;
  zero) echo '{"partial":false,"cases":[],"aggregates":{"casesTotal":0}}' > "$2" ;;
  pass) echo '{"partial":false,"suite":{"plugins":[]},"startedAt":"test","claudeVersion":"fixture","costUsd":0,"aggregates":{"casesTotal":1,"casesPassed":1},"cases":[{"name":"check","runsPerCase":1,"arms":{"with":[{"error":null,"passed":true}]},"aggregates":{"score":1}}]}' > "$2" ;;
esac
STUB
chmod +x claude
export PATH="$work:$PATH"
git add .
base="$(git write-tree)"
expect_result() {
  local expected=$1 text=$2 code=0
  shift 2
  export EVAL_OUT="$(mktemp -d "$work/results.XXXXXX")"
  "$@" > "$work/output" 2>&1 || code=$?
  if [[ $code != "$expected" ]] || ! grep -Fq "$text" "$work/output"; then
    cat "$work/output"
    echo "expected $expected and $text, got $code from $*" >&2
    exit 1
  fi
}
expect_result 2 UNCOVERED scripts/run-evals.sh empty
expect_result 2 UNCOVERED scripts/run-evals.sh cross
expect_result 2 UNCOVERED scripts/run-evals.sh example/typo
export MODE=zero
expect_result 2 UNCOVERED scripts/run-evals.sh example
export MODE=fail
expect_result 1 FAIL scripts/run-evals.sh empty example
export MODE=pass
expect_result 0 'PASS example/check' scripts/run-evals.sh example/check -- --model fixture
grep -q 'requested=fixture' "$work/output"
python3 scripts/eval-summary.py "$EVAL_OUT/example-check.json" "$EVAL_OUT/example-check.json" > "$work/summary"
grep -q 'check 1.00 (+0.00)' "$work/summary"
echo doc > plugins/example/README.md
expect_result 0 SKIP scripts/affected-evals.sh "$base"
echo changed >> plugins/example/skills/known/SKILL.md
expect_result 0 'PASS example' scripts/affected-evals.sh "$base" --run
echo changed > plugins/empty/action.py
expect_result 2 'UNCOVERED plugins/empty/action.py' scripts/affected-evals.sh "$base" --run
grep -q 'PASS example' "$work/output"
rm plugins/example/evals/check/prompt.md
expect_result 2 'UNCOVERED plugins/example/evals/check/prompt.md' scripts/affected-evals.sh "$base"
echo 'PASS eval runner and selector'
