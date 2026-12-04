---
name: validate
description: >
  Use when the user wants to check whether a change's spec artifacts are complete and
  well-formed before implementation. Triggers on validate the spec, check the proposal,
  is this change ready to apply, /validate, 驗一下 spec、檢查 spec 有沒有問題、
  這個 change 可以 apply 了嗎.
user-invocable: true
argument-hint: "[change-name]"
---

Validate spec artifacts for a change. **Structural and referential checks are ERROR** — a missing file or section, a broken mapping, a checkbox where none may be — because `/apply` and `/complete` parse exactly those. **Content-quality checks are WARN** — they describe what a good artifact usually looks like, and a spec that reads well without hitting the number is not blocked on it. Read-only: this skill never modifies an artifact.

---

**Input**: The argument is a change name (e.g., `/validate add-user-search`).

**Steps**

1. **Parse input**

   Extract `<change-name>` from the argument.

   If no change name provided:
   - List directories under `feature-spec/changes/` (excluding `archive/`)
   - If only one active change exists, auto-select it
   - If multiple, use **AskUserQuestion** to let the user choose
   - If none exist, report error: "No active changes found. Run `/propose` first."

2. **Verify change directory exists**

   Check that `feature-spec/changes/<name>/` exists. If not, report error with available changes.

3. **Run validation checks**

   Read all artifact files and validate against the rules below. Collect ALL issues before reporting.

4. **Generate report**

   Display the validation report (see Output Format below).

---

## Validation Rules

Any **ERROR** causes FAIL. **WARN** surfaces a quality risk and does **not** block implementation. Report both; only ERRORs flip the verdict. A rule is ERROR unless marked WARN.

### File Existence

| Check | Rule |
|-------|------|
| `proposal.md` | MUST exist |
| `design.md` | MUST exist |
| `tasks.md` | MUST exist |
| `specs/` directory | MUST exist and contain at least one `<capability>/spec.md` |

### proposal.md

| Check | Rule |
|-------|------|
| `## Why` section | MUST exist and be non-empty |
| `## What Changes` section | MUST exist and be non-empty |
| `## Capabilities` section | MUST exist |
| `### New Capabilities` or `### Modified Capabilities` | At least one MUST list capabilities |
| `## Impact` section | MUST exist and be non-empty |
| Capability naming | Each capability name MUST be kebab-case |
| Capability descriptions | Each capability MUST have a description after the name |

### design.md

| Check | Rule |
|-------|------|
| `## Context` section | MUST exist and be non-empty |
| `## Goals / Non-Goals` section | MUST exist |
| `**Goals:**` list | MUST exist and contain at least one item |
| `**Non-Goals:**` list | MUST exist and contain at least one item |
| `## Domain Model (DDD)` section | MUST exist when Backend impact is indicated in proposal |
| `## API Contract` section | MUST exist when both Backend and Frontend are impacted |
| `## External Boundary Contracts` section | SHOULD exist when proposal.md signals a value representation/format change (keywords in What Changes / Impact: rename, format, enum, serialize/serialization, type change, unit) that crosses a boundary. WARN if missing — an untraced egress is the most common cause of post-merge API breakage |
| `## Shared Types` section | MUST exist when both Backend and Frontend are impacted |
| `## Data Migration & Rollback` section | SHOULD exist when proposal.md signals a schema/data-model change (keywords in What Changes / Impact: migration, schema, column, table, index, alter, backfill, drop). WARN if missing — a schema change with no backfill/rollback plan is a common production incident |
| `## Decisions` section | MUST exist with at least one decision |
| Implementation strategy | `## Decisions` MUST state the implementation strategy — Contract-First or Walking Skeleton — with a reason. WARN if absent (the architect defaulted silently); ERROR if it states Walking Skeleton without naming the end-to-end path the skeleton proves, what is placeholdered per layer, and the harden order |
| Decision alternatives | Each **high-stakes** decision (irreversible, high blast-radius, or genuinely competing approaches — the classification `propose` → Step 7c (design.md) hands the architect) names at least one rejected alternative. WARN if one does not. A **routine** decision is one line naming the convention or Reference it follows — that IS its justification; never flag it for lacking alternatives |
| `## Risks / Trade-offs` section | MUST exist and be non-empty |

### tasks.md

| Check | Rule |
|-------|------|
| Numbered groups | MUST have at least one `## N. [Group]` heading |
| Checkbox format | All tasks MUST use `- [ ]` or `- [x]` checkbox format. Scoped to bullets under a `## N.` group heading — the `## 交付後由你執行` section is deliberately checkbox-free (`propose` → Step 7e, tasks.md) and a checkbox appearing there is the ERROR, since it would enter `/apply`'s progress count and `/complete`'s done-gate as a task no agent can ever close |
| Agent tag | Every task under a `## N.` group MUST carry exactly one parenthesised agent tag valid under `${CLAUDE_PLUGIN_ROOT}/references/agent-routing.md` → *Core roles* and *Stack packs*: a core tag, a *Known tags* entry, or a tag an installed pack declares. ERROR on a missing tag or one none of those covers — the orchestrator routes each group by it and has no agent for one it cannot map. WARN on a tag no installed pack declares — it will dispatch through the fallback |
| Single agent type per group | Each group SHOULD contain only one agent-type tag. WARN if a group mixes multiple agent types (e.g., both `(Backend)` and `(Frontend)` tasks in the same group). Mixed groups produce mixed-concern commits after squash. |
| Group heading descriptiveness | Group heading MUST NOT be just an agent type name (e.g., `Backend`, `Frontend`, `E2E`). It must describe the reviewable concern (e.g., `Search API and service layer`). |
| Dependency annotation format | If `<!-- depends: N[, M...] -->` is present on a heading, referenced group numbers MUST exist in tasks.md |
| Shared file conflict | If `design.md` has an Affected Files section, two independent groups (no dependency between them) MUST NOT both list the same file. ERROR — must add a dependency or merge the groups. This is a backstop only: it catches collisions only when files are enumerated per group. Catch-all wording ("rewrite all N consumers") hides the real paths, so the primary collision check is propose's Step 8a, Semantic self-review (grep the inventory). Do NOT assume this rule covers refactors. |
| Task numbering | Tasks MUST use `N.M` numbering (e.g., `1.1`, `1.2`, `2.1`) |
| Task verb | Each task description starts with a verb (Create, Implement, Add, Write, Configure). WARN |
| Empty groups | Groups MUST NOT be empty (no tasks under heading) |
| Reference pointer | Each group SHOULD carry a `Reference:` line mapping its technical operations to the existing code that already performs each (DB access → …, DI → …, error handling → …), `none` only for an operation with no precedent anywhere. WARN if missing, or if it collapses to a bare `Reference: none` for the whole group — the implementing and reviewing agents lose their per-operation anchor and the change risks style drift. |
| Repo annotation (multi-repo) | If a group heading carries a `<!-- repo: <path> -->` annotation, `<path>` MUST resolve to a directory on disk. ERROR if it does not. |
| Walking-skeleton harden coverage | When `design.md` chose **Walking Skeleton**: group 1 MUST be the end-to-end skeleton group, every **harden** group (one that replaces a skeleton placeholder) MUST depend on group 1 directly or transitively, and **every placeholder site named in the skeleton group's tasks MUST be replaced by a specific harden task**. ERROR on an uncovered site, on a catch-all harden task ("replace remaining placeholders"), or when the skeleton group is not group 1. Also ERROR if the skeleton group contains RED/GREEN unit-test tasks (it is an integration probe — see `test-driven-development` → *Walking Skeleton*) or lacks a task proving the end-to-end path runs. A group that touches none of the skeleton's placeholders (an unrelated capability, a docs group) is NOT required to depend on group 1 — do not force a false dependency |

### specs/\*/spec.md

| Check | Rule |
|-------|------|
| `### Requirement:` heading | Each spec MUST have at least one Requirement |
| SHALL/MUST keyword | Each Requirement text contains `SHALL` or `MUST`. WARN |
| `#### Scenario:` blocks | Each Requirement MUST have at least one Scenario |
| WHEN/THEN format | Each Scenario MUST contain `**WHEN**` and `**THEN**` lines |
| Requirement length | Requirement text over ~500 characters is usually two requirements. WARN |
| Scenario coverage | Each Requirement has at least 2 Scenarios (happy path + edge case). WARN |

### Referential Integrity

| Check | Rule |
|-------|------|
| Capability → spec mapping | Every capability in proposal.md `## Capabilities` MUST have a corresponding `specs/<capability-name>/spec.md` |
| Spec → capability mapping | Every `specs/<name>/` directory MUST correspond to a capability in proposal.md. **Enumerate directories, not `specs/*/spec.md` files** — an orphan left by an abandoned naming attempt is usually *empty*, so a file-glob walk never sees it while `/apply` still reads it as a capability with no acceptance criteria. An empty `specs/<name>/` is an ERROR whether or not its name matches a capability |
| Spec → task coverage | Every spec Requirement MUST be traceable to at least one task in tasks.md, **or to a bullet under `## 交付後由你執行`** (by keyword or description overlap). A handoff bullet naming the Requirement covers it, whatever kind of work it describes — `propose` → Step 7e (tasks.md) is what decides which work belongs in that section, and re-adjudicating the kind here just ERRORs a correctly-structured change. Covered by neither is an ERROR |

---

## Output Format

```
## Validation Report: <change-name>

### Results

[For each file/check, show result with icon:]
✓ proposal.md — all checks passed
✗ design.md — 1 error, 1 warning
  ✗ Missing `## Risks / Trade-offs` section
  ⚠ High-stakes decision "API Design" names no rejected alternative
✓ specs/user-search-api/spec.md — all checks passed
⚠ specs/user-search-ui/spec.md — 1 warning
  ⚠ Requirement "Search input field" has only 1 scenario (happy path + edge case expected)
✓ tasks.md — all checks passed
✓ Referential integrity — all checks passed

### Summary

Errors: N | Warnings: N
Total tasks: N (N complete, N pending — checkboxes under `## N.` group headings only; `## 交付後由你執行` is never counted)

### Verdict

✗ FAIL — N errors. Fix all errors before implementation.

OR

✓ PASS — 0 errors (N warnings — advisory, review but not blocking)
  Ready for implementation. Run `/apply <name>` to start.
```

---

## Guardrails

- Read every artifact and report every issue, grouped by file — never fail fast on the first error.
- Never modify artifact files — this is read-only validation.
