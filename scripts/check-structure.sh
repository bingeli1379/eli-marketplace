#!/usr/bin/env bash
set -uo pipefail

# Structural integrity check for the plugin marketplace.
# Catches the regression classes found in manual audits:
#   - invalid JSON manifests
#   - marketplace.json <-> on-disk plugin drift, for BOTH registries (Claude and Codex)
#   - skill/agent `name:` frontmatter not matching its directory/filename (silent load failure)
#   - skills missing from the central SOURCES.yaml registry
#   - bundled-file read instructions using a wrong-base relative path
#   - dangling references: a reference path or a `name.md` cross-reference that resolves to
#     nothing, and a glued `stepN` citation past the skill's real step count (what a rename
#     or a renumber leaves behind wherever the mention did not look like a path)
#   - a skill description over the harness's 1024-character cap, or a skill with both
#     invocation flags set (neither warns at load time)
#   - command-only skills drifting from their Codex invocation policy
#   - a plugin whose Claude and Codex plugin.json disagree on name, description or version
#   - an sdd-family skill no agent, sibling skill or core reference names (unreachable from dispatch)
#   - an sdd-<stack> pack without agents/<stack>-engineer.md, or whose description does not open
#     with its (Tag) (core discovers packs by that name and routes by that tag only), or whose
#     declared tags disagree with agent-routing.md's Known tags table
#
# Usage: ./scripts/check-structure.sh
# Exits non-zero if any ERROR is found (WARN does not fail the build). Wire into CI / pre-commit.

REPO_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$REPO_ROOT"

errors=0
warns=0
err()  { echo "ERROR: $*"; errors=$((errors + 1)); }
warn() { echo "WARN:  $*"; warns=$((warns + 1)); }

# the sdd-family skill registry — read by check 5, and by the upstream set that 7b and 7d share
SRC="plugins/sdd/skills/SOURCES.yaml"

# name: value from a markdown file's YAML frontmatter
get_name() {
  awk '/^---[[:space:]]*$/{c++; next}
       c==1 && /^name:/{sub(/^name:[[:space:]]*/,""); gsub(/["'\'']/,""); print; exit}
       c>=2{exit}' "$1"
}

# ---- 1. JSON validity (all manifests) ----
json_files=(".claude-plugin/marketplace.json")
[[ -f ".agents/plugins/marketplace.json" ]] && json_files+=(".agents/plugins/marketplace.json")
for p in plugins/*/; do
  for m in "${p}.claude-plugin/plugin.json" "${p}.codex-plugin/plugin.json"; do
    [[ -f "$m" ]] && json_files+=("$m")
  done
done
for f in "${json_files[@]}"; do
  python3 -m json.tool "$f" >/dev/null 2>&1 || err "invalid JSON: $f"
done

# ---- 2. marketplace.json <-> disk ----
if python3 -m json.tool .claude-plugin/marketplace.json >/dev/null 2>&1; then
  reg_sources=$(python3 -c "import json; print('\n'.join(p['source'] for p in json.load(open('.claude-plugin/marketplace.json'))['plugins']))")
  while IFS= read -r src; do
    [[ -z "$src" ]] && continue
    d="${src#./}"
    [[ -f "$d/.claude-plugin/plugin.json" ]] || err "marketplace.json source '$src' has no .claude-plugin/plugin.json"
  done <<< "$reg_sources"
  for p in plugins/*/; do
    name=$(basename "$p")
    echo "$reg_sources" | grep -qx "./plugins/$name" || err "plugin '$name' on disk is not registered in marketplace.json"
  done
fi

# ---- 2b. Codex marketplace (.agents) <-> disk ----
# The Codex manifest is a SECOND registry with the same drift risk, and nothing else notices when
# it falls behind: the Claude marketplace loads, this script passed, and the plugin is simply
# absent for Codex users. A plugin shipping a .codex-plugin/plugin.json declares Codex support,
# so it must be registered here too.
AGENTS_MP=".agents/plugins/marketplace.json"
if [[ -f "$AGENTS_MP" ]] && python3 -m json.tool "$AGENTS_MP" >/dev/null 2>&1; then
  agents_paths=$(python3 -c "
import json
for p in json.load(open('$AGENTS_MP'))['plugins']:
    src = p.get('source') or {}
    print(src.get('path', '') if isinstance(src, dict) else src)
")
  while IFS= read -r src; do
    [[ -z "$src" ]] && continue
    d="${src#./}"
    [[ -f "$d/.codex-plugin/plugin.json" ]] || err "$AGENTS_MP path '$src' has no .codex-plugin/plugin.json"
  done <<< "$agents_paths"
  for p in plugins/*/; do
    name=$(basename "$p")
    [[ -f "${p}.codex-plugin/plugin.json" ]] || continue
    echo "$agents_paths" | grep -qx "./plugins/$name" || err "plugin '$name' ships a .codex-plugin manifest but is not registered in $AGENTS_MP"
  done
fi

# ---- 3. skill name == parent directory ----
for s in plugins/*/skills/*/SKILL.md; do
  [[ -f "$s" ]] || continue
  dir=$(basename "$(dirname "$s")")
  nm=$(get_name "$s")
  [[ -n "$nm" ]] || { err "skill has no name: frontmatter ($s)"; continue; }
  [[ "$nm" == "$dir" ]] || err "skill name '$nm' != directory '$dir' ($s) — silent load failure"
done

# ---- 4. agent name == filename ----
for a in plugins/*/agents/*.md; do
  [[ -f "$a" ]] || continue
  base=$(basename "$a" .md)
  nm=$(get_name "$a")
  [[ -n "$nm" ]] || { err "agent has no name: frontmatter ($a)"; continue; }
  [[ "$nm" == "$base" ]] || err "agent name '$nm' != filename '$base' ($a)"
done

# ---- 4b. sdd-<stack> pack naming contract ----
pack_tags=""
# Core finds a pack only as `sdd-<stack>:<stack>-engineer` (plugins/sdd/references/agent-routing.md
# › Stack packs); a pack whose engineer is named otherwise installs fine and is never dispatched.
for d in plugins/sdd-*/; do
  stack=$(basename "$d"); stack=${stack#sdd-}
  [[ "$stack" =~ ^[a-z0-9-]+$ ]] || err "sdd pack name 'sdd-$stack' is not lowercase [a-z0-9-] ($d)"
  agent="${d}agents/${stack}-engineer.md"
  [[ -f "$agent" ]] || { err "sdd pack '$d' has no agents/${stack}-engineer.md — core cannot discover it"; continue; }
  # the task tag is the description's opening "(Tag)"; the first description line is where it sits
  desc=$(awk '/^description:/{f=1; sub(/^description:[ >|-]*/,""); if($0!="") {print; exit}; next} f{sub(/^ +/,""); print; exit}' "$agent")
  [[ "$desc" =~ ^\([A-Za-z0-9-]+(,\ [A-Za-z0-9-]+)*\)\  ]] || err "sdd pack agent $agent description does not open with its (Tag) — it is discovered but takes no tasks"
  pack_tags+="sdd-${stack} ${desc%%)*})"$'\n'
done
# Known tags' "Packs here" column restates each pack's declaration; the two must agree both ways.
ROUTING=plugins/sdd/references/agent-routing.md
if [[ -f "$ROUTING" ]]; then
  while IFS= read -r line; do [[ -n "$line" ]] && err "$line"; done < <(PACK_TAGS="$pack_tags" python3 - "$ROUTING" <<'PY'
import os, re, sys
declared = set()
for row in os.environ["PACK_TAGS"].splitlines():
    if not row.strip():
        continue
    pack, tags = row.split(" ", 1)
    for t in tags.strip("()").split(", "):
        declared.add((pack, t))
listed = set()
for line in open(sys.argv[1]):
    m = re.match(r"\| `\(([^)]+)\)` \|[^|]*\| ([^|]*) \|", line)
    if m:
        for pack in re.findall(r"sdd-[a-z0-9-]+", m.group(2)):
            listed.add((pack, m.group(1)))
for pack, tag in sorted(declared - listed):
    print(f"{pack} declares ({tag}) but agent-routing.md › Known tags does not list it under that tag")
for pack, tag in sorted(listed - declared):
    print(f"agent-routing.md › Known tags lists {pack} under ({tag}) but its agent does not declare it")
PY
)
fi

# ---- 5. SOURCES.yaml central registry coverage (WARN) ----
# SOURCES.yaml is the registry for the sdd family ONLY (core + sdd-* packs),
# not for unrelated plugins (dev-workflow, issue-tracing, ...).
if [[ -f "$SRC" ]]; then
  for s in plugins/sdd/skills/*/SKILL.md plugins/sdd-*/skills/*/SKILL.md; do
    [[ -f "$s" ]] || continue
    nm=$(basename "$(dirname "$s")")
    grep -qE "^${nm}:" "$SRC" || warn "sdd-family skill '$nm' is not registered in $SRC"
  done
fi

# ---- 6. wrong-base bundled-file read (WARN) ----
# A read/load instruction pointing at a `skills/...` path from inside a skill/agent body
# resolves against the wrong base (cwd, or a doubled skill path). Skill-local reads should
# use `references/x` / `templates/x`; plugin-level reads need ${CLAUDE_PLUGIN_ROOT}/skills/...
while IFS= read -r hit; do
  warn "possible wrong-base bundled read: $hit"
done < <(grep -rnE --exclude-dir=.baselines '(Read|Load|Open) [^`]{0,40}`skills/' plugins/*/skills plugins/*/agents 2>/dev/null | grep -v 'CLAUDE_PLUGIN_ROOT')

# ---- 7. reference integrity (dangling .md mentions, step citations, orphan files) ----
# The regression class that keeps recurring: a reference file gets renamed, or a skill's
# steps get renumbered, and the mentions are updated only where they LOOK like a path.
# Bare `` `name.md` `` cross-references and `step N` citations survive, pointing at nothing —
# and nothing complains, because the skill still loads fine.
# Deliberately NOT checked: a bare `name.md` inside a SKILL.md body. Those legitimately name
# files in the USER's project (spec artifacts like design.md / tasks.md, an audited repo's
# CONTRIBUTING.md), and nothing distinguishes them from a bundled cross-reference — flagging
# them buries the real hits under noise. A bare name inside references/ IS checked: those
# files cross-reference their siblings, they do not discuss user artifacts.
# Batched on purpose: one grep per assertion over the whole tree, not one per file. The
# per-file version spawned ~3000 greps and took 15s+ — slow enough that the check starts
# getting skipped, which costs more than it finds. (No associative arrays: macOS ships bash 3.2.)
# skills/.baselines/ holds upstream bodies verbatim (update-skills.sh --snapshot): their paths
# point into the upstream repo and are never edited here, so every recursive scan excludes it.

skill_dir_of() {  # the skills/<name> dir owning a file, whether it is SKILL.md or a reference
  # parameter expansion, not dirname/basename: those are external processes, and at ~2000 calls
  # they cost more than every grep in this script combined.
  local d="${1%/*}"
  case "$d" in
    */references|*/templates)  echo "${d%/*}";;
    # a nested reference tree (turborepo ships references/<topic>/<file>.md) — strip from the
    # FIRST references|templates segment, or the owner resolves to the subdirectory itself and
    # every lookup below it is checked against a base that does not exist
    */references/*)            echo "${d%%/references/*}";;
    */templates/*)             echo "${d%%/templates/*}";;
    *)                         echo "$d";;
  esac
}

resolves() {  # $1 = skill dir, $2 = bundled .md name
  # a single-character stem (`x.md`, `y.md`) is an illustrative placeholder in prose, not a path
  [[ "$2" =~ ^.\.md$ ]] && return 0
  local p="${1%/skills/*}"
  [[ -f "$1/references/$2" || -f "$1/templates/$2" || -f "$1/$2" \
     || -f "$p/references/$2" || -f "$p/agents/$2" || -f "$p/$2" ]] && return 0
  # nested reference trees, one level down. Only reached once every flat lookup has missed, so
  # the glob costs nothing on the common path (builtin globbing, no subshell).
  local n
  for n in "$1"/references/*/"$2" "$1"/templates/*/"$2"; do
    [[ -f "$n" ]] && return 0
  done
  return 1
}

# 7a. a path-shaped mention names a bundled location explicitly — it must resolve
while IFS= read -r line; do
  [[ -z "$line" ]] && continue
  f="${line%%:*}"; md="${line#*:}"; md="${md##*/}"
  resolves "$(skill_dir_of "$f")" "$md" || err "dangling reference path '$md' in $f"
done < <(grep -rHoE --exclude-dir=.baselines '(references|templates|agents)/[A-Za-z0-9._-]+\.md' plugins/*/skills 2>/dev/null | sort -u)

# The set of upstream-mirrored skills (SOURCES.yaml `repo:` is a URL), shared by 7b and 7d.
# Membership is tested with bash pattern matching, NOT `grep <<<` — a herestring plus a grep
# spawn per file was ~1200 processes and ~10s here, while the greps themselves cost ~140ms.
upstream_skills=$([[ -f "$SRC" ]] && awk '/^[a-z0-9-]+:/{k=$1} /repo: *https?:\/\//{print k}' "$SRC" | tr -d ':')
upstream_set=$'\n'"$upstream_skills"$'\n'

# 7b. a bare `name.md` inside a reference/template file — a sibling pointer, so it must resolve.
# Upstream-mirrored skills are skipped for the same reason 7d skips them: their bodies are
# replaced on the next sync, so a fix here is lost — and the mirrored docs legitimately name
# files belonging to the tool they document (VitePress routing discusses `index.md`), which is
# a filename in the READER's project, not a pointer to a sibling of this skill.
while IFS= read -r line; do
  [[ -z "$line" ]] && continue
  f="${line%%:*}"; md="${line#*:}"; md="${md//\`/}"
  [[ "$md" =~ ^(SKILL|README|CHANGELOG|CLAUDE|AGENTS|MEMORY)\.md$ ]] && continue
  skill="${f#*/skills/}"; skill="${skill%%/*}"
  [[ "$upstream_set" == *$'\n'"$skill"$'\n'* ]] && continue
  resolves "$(skill_dir_of "$f")" "$md" || err "dangling cross-reference '$md' in $f"
done < <(grep -rHoE '`[A-Za-z0-9._-]+\.md`' plugins/*/skills/*/references plugins/*/skills/*/templates 2>/dev/null | sort -u)

# 7c. a GLUED `stepN` citation is a filename stem, not prose — it must be a real step of the
# owning skill. Spaced prose ("propose's Step 9a") is a legitimate cross-skill citation and is
# left alone; renaming stepN-*.md files is what leaves the glued ones behind.
while IFS= read -r line; do
  [[ -z "$line" ]] && continue
  f="${line%%:*}"; n="${line#*:}"; n="${n//[!0-9]/}"
  sdir=$(skill_dir_of "$f")
  [[ -f "$sdir/SKILL.md" ]] || continue
  nsteps=$(grep -cE '^[0-9]+\. \*\*' "$sdir/SKILL.md")
  (( nsteps > 0 && n > nsteps )) \
    && err "glued citation 'step$n' in $f, but $sdir has only $nsteps steps"
done < <(grep -rHoE --exclude-dir=.baselines '[Ss]tep[0-9]+' plugins/*/skills 2>/dev/null | sort -u)

# 7d. a skill-level reference file nobody in the plugin points at (WARN). One pass per plugin
# collecting every .md name it mentions, then a set lookup. Upstream-mirrored skills are
# skipped (SOURCES.yaml `repo:` is a URL): their bodies are replaced on the next sync, so a
# pointer added there is lost and the warning would never clear.
for p in plugins/*/; do
  # all three spellings count as a mention: a bare `name.md`, a path-shaped `references/name.md`,
  # and a based one `${CLAUDE_SKILL_DIR}/references/name.md` — the form the authoring rules ask for.
  # A markdown link target `](references/name.md)` counts too: forked upstream bodies point that way.
  mentioned=$( { grep -rhoE '`[A-Za-z0-9._/${}-]+\.md`' "$p" 2>/dev/null | tr -d '`'
                 grep -rhoE '\]\([A-Za-z0-9._/${}-]+\.md\)' "$p" 2>/dev/null | sed -E 's|^\]\(||; s|\)$||'
               } | sed -E 's|.*/||' | sort -u)
  mentioned_set=$'\n'"$mentioned"$'\n'
  for r in "$p"skills/*/references/*.md; do
    [[ -f "$r" ]] || continue
    skill="${r%/references/*}"; skill="${skill##*/}"
    [[ "$upstream_set" == *$'\n'"$skill"$'\n'* ]] && continue
    rb="${r##*/}"
    [[ "$mentioned_set" == *$'\n'"$rb"$'\n'* ]] \
      || warn "orphan reference file, nothing points at it: $r"
  done
done

# ---- 8. frontmatter hard limits ----
# The harness caps a description at 1024 characters, and a skill with both invocation flags set
# has nothing left that can reach it. Neither warns at load time, so an edit that tips a
# description over the cap fails silently; skill-authoring's own description sat 6 characters
# under it. Measured in python, not awk: awk's length() counts bytes on macOS and the Chinese
# trigger phrasings would read as over the cap.
read -r -d '' FM_CHECK <<'PY'
import glob, re
for p in sorted(glob.glob("plugins/*/skills/*/SKILL.md")):
    m = re.match(r"---\n(.*?)\n---\n", open(p, encoding="utf-8").read(), re.S)
    if not m:
        continue
    fm = m.group(1)
    d = re.search(r"^description:[ \t]*(.*(?:\n[ \t]+.*)*)", fm, re.M)
    v = " ".join(s.strip() for s in d.group(1).split("\n")).strip() if d else ""
    v = re.sub(r"^[>|][-+]?\s*", "", v)
    if v[:1] in "\"'" and v[-1:] == v[:1]:
        v = v[1:-1].replace('\\"', '"')
    if len(v) > 1024:
        print("description is %d characters, over the 1024 harness cap (%s)" % (len(v), p))
    if re.search(r"^disable-model-invocation:[ \t]*true", fm, re.M) and re.search(r"^user-invocable:[ \t]*false", fm, re.M):
        print("disable-model-invocation and user-invocable: false together leave nothing able to reach the skill (%s)" % p)
PY
while IFS= read -r line; do
  [[ -z "$line" ]] && continue
  err "$line"
done < <(python3 -c "$FM_CHECK")

python3 scripts/sync-codex-skill-policy.py || err "Codex skill invocation policy drift"

# ---- 9. Claude <-> Codex plugin.json parity ----
# The two manifests carry the same name/description/version, and nothing reads them side by side:
# a skill added to a plugin landed in the Claude description and silently not in the Codex one.
# shortDescription is deliberately terser, so it is not compared.
read -r -d '' PARITY_CHECK <<'PY'
import glob, json, os
for c in sorted(glob.glob("plugins/*/.claude-plugin/plugin.json")):
    x = c.replace(".claude-plugin", ".codex-plugin")
    if not os.path.isfile(x):
        continue
    try:
        a, b = json.load(open(c)), json.load(open(x))
    except ValueError:
        continue
    for k in ("name", "description", "version"):
        if a.get(k) != b.get(k):
            print("%s differs between %s and %s" % (k, c, x))
PY
while IFS= read -r line; do
  [[ -z "$line" ]] && continue
  err "$line"
done < <(python3 -c "$PARITY_CHECK")

# ---- 10. every sdd-family skill is named by something that can load it ----
# A dispatched subagent is not fed the skill catalogue, so a skill that no agent, sibling skill
# or core reference names is never loaded by one (plugins/sdd/CLAUDE.md: demoting without a
# signal-gated pointer "silently kills the triggering"). Observed: 37 pack skills shipped with
# no pointer at all. A name in a README, CLAUDE.md or SOURCES.yaml is documentation, not a
# pointer, so those are not searched.
read -r -d '' REACH_CHECK <<'PY'
import glob, os, re
skills = sorted(p.split("/")[3] for p in glob.glob("plugins/sdd*/skills/*/SKILL.md"))
# an upstream-mirrored body is not a pointer the repo wrote (a sync can drop it), and its prose
# names tools and config keys that share a skill's name — `vite` in a Nuxt reference passed as one
src = open("plugins/sdd/skills/SOURCES.yaml", encoding="utf-8").read()
upstream = {n for n, body in re.findall(r"^([\w-]+):\n((?:[ \t]+.*\n?)+)", src, re.M)
            if not re.search(r"^\s+repo:\s*original\s*$", body, re.M)}
files = glob.glob("plugins/sdd*/agents/*.md") + glob.glob("plugins/sdd/references/*.md") \
      + [f for f in glob.glob("plugins/sdd*/skills/*/**/*.md", recursive=True) if f.split("/")[3] not in upstream]
corpus = {f: open(f, encoding="utf-8").read() for f in files}
for s in skills:
    # three forms load a skill: a backticked name (`complete` or `docker` bare are ordinary words,
    # so a bare-word match passes on prose that points at nothing), a `skills:` frontmatter
    # preload entry, and a read by path
    n = re.escape(s)
    pat = re.compile(r"`(?:/|sdd[\w-]*:)?" + n + r"`|^\s+- " + n + r"\s*$|/skills/" + n + r"/", re.M)
    if not any(pat.search(t) for f, t in corpus.items() if "/skills/%s/" % s not in f):
        print("sdd-family skill '%s' is named by no agent, sibling skill or core reference — nothing dispatched can load it" % s)
PY
while IFS= read -r line; do
  [[ -z "$line" ]] && continue
  err "$line"
done < <(python3 -c "$REACH_CHECK")

echo ""
echo "Structure check: $errors error(s), $warns warning(s)"
[[ $errors -eq 0 ]]
