#!/usr/bin/env bash
# List the eval cases a change can affect, as scripts/run-evals.sh targets.
# Usage: scripts/affected-evals.sh [base] [--run [-- extra eval flags]]
#   base   what the change is measured from (default: the merge-base with main);
#          uncommitted and untracked files count as changed
#   --run  hand the selection to scripts/run-evals.sh instead of printing it
#
# A skill's body reaches only the cases that guard it, but every description
# sits in one listing the model picks from, so a description edit can steal or
# lose a phrasing anywhere that listing is shared. Hence the widening below:
#   skill body / its bundled files   cases whose description guards that skill
#   skill frontmatter                + every routing case of the plugin, of the
#                                    plugins depending on it, and of the cross
#                                    suite cases loading it; + any case whose
#                                    grader names the skill
#   other plugin files               the plugin's whole suite, its dependents'
#                                    routing cases, cross cases loading it
#   a case's own files               that case
#   the eval scripts                 everything
# A case whose description names no skill (no " › ") always runs.
# Exit 2 if any changed plugin input has no matching eval, even alongside runnable targets.
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$root"

base="" run=false extra=()
while [[ $# -gt 0 ]]; do
  case "$1" in
    --run) run=true ;;
    --) shift; extra=("$@"); break ;;
    *) base="$1" ;;
  esac
  shift
done
base="${base:-$(git merge-base HEAD main)}"

work="$(mktemp -d)"; trap 'rm -rf "$work"' EXIT
sel="$work/selection"
touch "$sel"
uncovered=false

# Every case as "<target>\t<case dir>", target being plugin/case or cross/case.
all_cases() {
  local f d
  for f in plugins/*/evals/*/prompt.md cross-evals/*/prompt.md; do
    [[ -f "$f" ]] || continue
    d="${f%/prompt.md}"
    if [[ "$d" == cross-evals/* ]]; then
      printf 'cross/%s\t%s\n' "${d#cross-evals/}" "$d"
    else
      printf '%s/%s\t%s\n' "$(echo "$d" | cut -d/ -f2)" "$(basename "$d")" "$d"
    fi
  done
}

desc_of() { grep -m1 '^description:' "$1/prompt.md" || true; }
is_routing() { grep -qE '^tags:.*\brouting\b' "$1/prompt.md"; }
loads_plugin() { grep -qE "^plugins:.*[\"/]$2\"" "$1/prompt.md"; }
names_skill() { grep -qE "\\)\\?$2\"'" "$1"/graders/*.md 2>/dev/null; }

add_all() { all_cases | cut -f1 >> "$sel"; }

add_guarding() {  # plugin skill
  local t d re
  while IFS=$'\t' read -r t d; do
    re="(Guards |and |[ (])($1:)?$2 ›"; [[ "$(desc_of "$d")" =~ $re ]] && echo "$t" >> "$sel"
  done < <(all_cases)
  return 0
}

add_plugin_cases() {  # plugin [routing-only]
  local t d
  while IFS=$'\t' read -r t d; do
    [[ "$t" == "$1"/* ]] || continue
    if [[ -n "${2:-}" ]]; then is_routing "$d" || continue; fi
    echo "$t" >> "$sel"
  done < <(all_cases)
  return 0
}

add_cross_loading() {  # plugin
  local t d
  while IFS=$'\t' read -r t d; do
    [[ "$t" == cross/* ]] && loads_plugin "$d" "$1" && echo "$t" >> "$sel"
  done < <(all_cases)
  return 0
}

add_naming() {  # skill
  local t d
  while IFS=$'\t' read -r t d; do
    names_skill "$d" "$1" && echo "$t" >> "$sel"
  done < <(all_cases)
  return 0
}

dependents_of() {  # plugin
  local m
  for m in plugins/*/.claude-plugin/plugin.json; do
    grep -qE "\"dependencies\"" "$m" && grep -qE "\"$1(@[^\"]*)?\"" "$m" \
      && echo "$m" | cut -d/ -f2
  done
  return 0
}

frontmatter() { awk 'NR==1&&/^---$/{f=1;next} f&&/^---$/{exit} f'; }

frontmatter_changed() {  # path
  local before after
  before="$(git show "$base:$1" 2>/dev/null | frontmatter || true)"
  after="$( [[ -f "$1" ]] && frontmatter < "$1" || true)"
  [[ "$before" != "$after" ]]
}

plugin_wide() {  # plugin
  local dep
  add_plugin_cases "$1"
  add_cross_loading "$1"
  for dep in $(dependents_of "$1"); do add_plugin_cases "$dep" routing; done
}

description_wide() {  # plugin skill
  plugin_wide_routing "$1"
  add_naming "$2"
}

plugin_wide_routing() {  # plugin
  local dep
  add_plugin_cases "$1" routing
  add_cross_loading "$1"
  for dep in $(dependents_of "$1"); do add_plugin_cases "$dep" routing; done
}

git diff --no-renames --name-only "$base" > "$work/files"
git ls-files --others --exclude-standard >> "$work/files"
sort -u "$work/files" > "$work/changed"
while IFS= read -r f; do
  [[ -n "$f" ]] || continue
  before=$(wc -l < "$sel")
  case "$f" in
    scripts/run-evals.sh|scripts/affected-evals.sh|scripts/eval-summary.py|scripts/codex-evals.py) add_all ;;
    cross-evals/*/*) [[ -f "cross-evals/$(echo "$f" | cut -d/ -f2)/prompt.md" ]] && echo "cross/$(echo "$f" | cut -d/ -f2)" >> "$sel" ;;
    plugins/*/evals/*/*) [[ -f "$(echo "$f" | cut -d/ -f1-4)/prompt.md" ]] && echo "$(echo "$f" | cut -d/ -f2)/$(echo "$f" | cut -d/ -f4)" >> "$sel" ;;
    plugins/*/CHANGELOG.md|plugins/*/README.md) continue ;;
    plugins/*/skills/*/SKILL.md)
      p="$(echo "$f" | cut -d/ -f2)"; s="$(echo "$f" | cut -d/ -f4)"
      add_guarding "$p" "$s"
      frontmatter_changed "$f" && description_wide "$p" "$s"
      ;;
    plugins/*/skills/*/*) add_guarding "$(echo "$f" | cut -d/ -f2)" "$(echo "$f" | cut -d/ -f4)" ;;
    plugins/*/*) plugin_wide "$(echo "$f" | cut -d/ -f2)" ;;
    *) continue ;;
  esac
  if [[ $(wc -l < "$sel") -eq $before ]]; then
    echo "UNCOVERED $f" >&2
    uncovered=true
  fi
done < "$work/changed"

# Cases that guard no named skill cannot be reached by the mapping above.
if [[ -s "$sel" ]]; then
  while IFS=$'\t' read -r t d; do
    [[ "$(desc_of "$d")" == *' › '* ]] || echo "$t" >> "$sel"
  done < <(all_cases)
fi

# Keep only targets that still exist (a deleted case is not runnable), and
# collapse a plugin whose every case is selected into the plugin itself.
known="$(all_cases | cut -f1)"
picked="$(sort -u "$sel" | grep -xF "$known" || true)"
targets="$(for g in $(echo "$picked" | cut -d/ -f1 | sort -u); do
  mine="$(echo "$picked" | grep "^$g/" || true)"
  if [[ "$(echo "$mine" | wc -l)" -eq "$(echo "$known" | grep -c "^$g/")" ]]; then
    echo "$g"
  else
    echo "$mine"
  fi
done)"

# A description that sends the reader to another plugin's skill by name marks
# a boundary only a cross case can test, unless one plugin depends on the other.
warn_uncovered() {
  local f p s names n owner covered
  for f in plugins/*/skills/*/SKILL.md; do
    p="$(echo "$f" | cut -d/ -f2)"; s="$(echo "$f" | cut -d/ -f4)"
    # A folded description wraps mid-sentence, so join it into one spaced line;
    # "use the a, b, and c" names three skills.
    names="$(frontmatter < "$f" | awk '/^description:/{d=1} d&&/^[a-z-]+:/&&!/^description:/{exit} d' \
      | tr '\n' ' ' | tr -s ' ' \
      | grep -oE '(use|NOT|see) (the )?/?([a-z0-9-]+:)?[a-z0-9]+(-[a-z0-9]+)+((,| and| or)+ (the )?/?([a-z0-9-]+:)?[a-z0-9]+(-[a-z0-9]+)+)*' \
      | grep -oE '[a-z0-9]+(-[a-z0-9]+)+' | sort -u || true)"
    for n in $names; do
      for owner in $(ls -d plugins/*/skills/"$n" 2>/dev/null | cut -d/ -f2); do
        [[ "$owner" == "$p" ]] && continue
        [[ " $(dependents_of "$owner" | tr '\n' ' ') " == *" $p "* ]] && continue
        [[ " $(dependents_of "$p" | tr '\n' ' ') " == *" $owner "* ]] && continue
        covered="$(all_cases | cut -f2 | grep '^cross-evals/' | while read -r d; do
             names_skill "$d" "$s" && names_skill "$d" "$n" && echo hit
           done || true)"
        [[ -n "$covered" ]] || echo "warning: $p:$s names $owner:$n with no cross case naming both" >&2
      done
    done
  done
  return 0
}
warn_uncovered

if [[ -z "$targets" ]]; then
  if $uncovered; then exit 2; fi
  echo "SKIP no eval case is affected since $(git rev-parse --short "$base")" >&2
  exit 0
fi
if $run; then
  # shellcheck disable=SC2086
  "$root/scripts/run-evals.sh" $targets -- ${extra[@]+"${extra[@]}"}
else
  echo "$targets"
fi
if $uncovered; then exit 2; fi
