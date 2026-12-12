#!/usr/bin/env bash
# Exercise the actual runner and selector against an isolated repository, offline.
set -euo pipefail
work="$(mktemp -d)"; trap 'rm -rf "$work"' EXIT
mkdir -p "$work/scripts"
cp "$(dirname "$0")"/{run-evals.sh,affected-evals.sh,eval-summary.py,codex-evals.py} "$work/scripts/"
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
unset CODEX_THREAD_ID CODEX_SESSION_ID CLAUDECODE CLAUDE_CODE_ENTRYPOINT
export PATH="$work:$PATH" EVAL_ENGINE=claude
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

# Hide the real CLIs even when both are installed on the test host.
mkdir bin plugins/example/.codex-plugin plugins/example/evals/check/graders
for tool in bash python3 dirname basename date mkdir mktemp grep cat rm mv; do
  ln -s "$(command -v "$tool")" "bin/$tool"
done
mv claude bin/
echo '{"version":"1"}' > plugins/example/.codex-plugin/plugin.json
printf '%s\n' --- 'name: known' 'description: Select for example requests' --- > plugins/example/skills/known/SKILL.md
cd plugins/example/evals/check
printf '%s\n' --- 'allowed_tools: [Skill]' 'max_turns: 5' --- 'Example request' > prompt.md
printf '%s\n' --- 'type: tool_used' 'tool: Skill' 'input_match: example:known' --- > graders/fired.md
printf '%s\n' --- 'type: regex' 'pattern: expected' --- > graders/text.md
printf '%s\n' --- 'type: llm' --- 'Require expected.' > graders/judge.md
cd "$work"
cat > codex <<'STUB'
#!/usr/bin/env bash
if [[ $1 == --version ]]; then echo codex-fixture; exit; fi
[[ $* == *"--sandbox read-only"* ]] || exit 1
read -r first
if [[ $first == Grade* ]]; then
  text=PASS
  if [[ $MODE == badjudge ]]; then text=maybe; fi
else
  text=expected
  if [[ $MODE == recovered ]]; then
    echo '{"type":"error","message":"Reconnecting... 1/5"}'
  fi
  if [[ $MODE == wrong ]]; then text=incorrect; fi
  if [[ $MODE != silent ]]; then
    echo '{"type":"item.completed","item":{"type":"command_execution","command":"cat example/skills/known/SKILL.md","exit_code":0,"aggregated_output":"skill"}}'
  fi
fi
echo '{"type":"item.completed","item":{"type":"agent_message","text":"'"$text"'"}}'
echo '{"type":"turn.completed","usage":{"input_tokens":3,"output_tokens":1}}'
STUB
chmod +x codex
export EVAL_ENGINE=auto CODEX_THREAD_ID=fixture
runner=./scripts/run-evals.sh
export PATH="$work/bin"
expect_result 1 'codex is not installed' "$runner" example
mv codex bin/
expect_result 0 'tokens in/out 6/2' "$runner" example -- --runs 1
EVAL_ENGINE=claude expect_result 1 'conflicts' "$runner" example
CLAUDECODE=1 expect_result 1 'ambiguous' "$runner" example
unset CODEX_THREAD_ID
export CLAUDECODE=1
expect_result 0 'engine: claude' "$runner" example
EVAL_ENGINE=codex expect_result 1 'conflicts' "$runner" example
mv bin/claude .
expect_result 1 'claude is not installed' "$runner" example
unset CLAUDECODE
expect_result 0 'engine: codex' "$runner" example -- --runs 1
export EVAL_ENGINE=claude
expect_result 1 'claude is not installed' "$runner" example
export EVAL_ENGINE=codex MODE=silent
expect_result 1 'FAIL example' "$runner" example -- --runs 1
failed="$EVAL_OUT/example.json"
export MODE=pass
expect_result 0 'PASS example' "$runner" example -- --runs 1
passed="$EVAL_OUT/example.json"
echo '{"check":2}' > "$EVAL_OUT/example.interventions.json"
python3 scripts/eval-summary.py "$failed" "$EVAL_OUT"/*.json "$failed" > "$work/history"
grep -q 'recurring cases 1/1 (100.0%)' "$work/history"
grep -q 'interventions=2' "$work/history"
grep -q 'interventions=unknown' "$work/history"
export MODE=recovered
expect_result 0 'PASS example' "$runner" example -- --runs 1
export MODE=badjudge
expect_result 1 'Invalid judge response' "$runner" example -- --runs 1
export MODE=wrong
expect_result 1 'FAIL example' "$runner" example -- --runs 1
export MODE=pass
printf '%s\n' --- 'type: tool_used' 'tool: Skill' 'input_match: example:known' 'min: 0' 'max: 0' 'arm: both' --- > plugins/example/evals/check/graders/silent.md
expect_result 1 'FAIL example' "$runner" example -- --runs 1
cd plugins/example/evals/check
rm graders/*.md
printf '%s\n' --- 'allowed_tools: [Read]' 'max_turns: 5' --- 'Read example/skills/known/SKILL.md' > prompt.md
printf '%s\n' --- 'type: tool_used' 'tool: Read' 'input_match: skills/known/SKILL[.]md' --- > graders/read.md
printf '%s\n' --- 'name: known' 'disable-model-invocation: true' --- > ../../skills/known/SKILL.md
cd "$work"
expect_result 0 'PASS example' "$runner" example -- --runs 1
export MODE=silent
expect_result 1 'FAIL example' "$runner" example -- --runs 1
mv bin/codex .
export EVAL_ENGINE=auto
expect_result 1 'not installed' "$runner" example
echo 'PASS engine selection and Codex graders'
