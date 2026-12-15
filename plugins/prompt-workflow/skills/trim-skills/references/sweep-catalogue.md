# Sweep catalogue

Two open sets: where drag hides, which the slice audit hunts, and what a trim breaks, which the review after it hunts. Each entry says what to look for; the instance after it is the observed case, not the boundary.

## Where drag hides

- **Bundled references a previous trim never reached.** Trim passes edit `SKILL.md` bodies and leave their references alone, so a reference whose last commit is the repo's first is the first place to look. Observed (2026-10): about 4,600 of 5,100 removable lines sat in references untouched since the repo's first commit, a month after their `SKILL.md` files had been trimmed.
- **Textbook material** — primers on what the model already knows (query plans, normal forms, mocking anti-patterns), with no recorded failure behind them. They drift from the skill that points at them: observed, a reference demonstrating a global setting raise its own skill called a last resort.
- **A rule restated across files** — written in full in a skill and again in its reference, an agent, or a workflow step. One copy stays; the others become pointers.
- **Guardrails restating their own file's steps.**
- **Dead modes** — a mode, branch, or template no caller reaches. Observed: an orchestrator's free-form mode with zero direct spawns in transcripts, still carrying a report template that competed with the adopting skill's.
- **Workarounds for behaviour now native** — an instruction the harness or a tool now enforces itself (a "do not poll or sleep" the harness now blocks; a parameter the tool schema now marks required). A recipe calling a tool in a way it never supported belongs here too: observed, a Grafana templating function sent as a PromQL query.
- **Emphasis volume** — caps, "NOT optional", a third restatement, around a rule nobody recorded being skipped.
- **Harness structure that makes a decision the model now makes itself** — a review or re-check after every step instead of once on the finished work, a mandatory hand-off to a sub-agent instead of one offered, fixed roles split by stack or org chart, or kept apart only by skills, instructions or examples the current model no longer needs to produce the same output, instead of by a separation a stronger model does not erase (a runtime-enforced permission set or a distinct acceptance standard; a clean context justifies a fresh dispatch, not a named role, per authoring-rules' *A separate agent role earns its file*), a token or time budget sized for an older model, or a limit the run cannot see. Measured by Anthropic on a support-desk benchmark with Opus 5.5 ([Unhobbling agent harnesses](https://claude.dev/blog/unhobbling-agent-harnesses/), 2026-12-08): a reviewer on every tool call raised cost per ticket ~89% and a mandatory delegation ~55%, neither with an accuracy gain; a 6,000-token budget for 12 tickets resolved 41% of the late ones against 100% at 40,000.
- **Leftovers of one-point edits** — a reference section, template field, config key or script flag no step names any more; a sentence that only contrasts something already removed. Whole files left unreached are the file scan's to find; this entry is the part inside a file that is still reached.
- **Prose and its script disagreeing** — the prose promises behaviour the script does not have (a cache it never reads, a flag it does not accept, an output field it does not emit), or the script carries a mode, flag or output no prose drives. Read both sides: either one alone reads correct.

## What a trim breaks

Every class below was introduced by a trim and caught only by a review afterwards (observed, 2026-10).

- **A condition deleted with its sentence.** The removed bullet carried a condition the surviving rule did not: a "categorize a commit without a Conventional Commits prefix by its diff" line was what kept a mechanical bump rule from calling an unprefixed feature a patch.
- **A shorter form that covers less.** A credential rule shortened from "anything pasted to chat" to "chain notes and dumps", while the rule still covering chat loaded only at a later step; a ban merged into a neighbour that named only three of the cases.
- **The surviving copy loads for some readers only.** Deleting a duplicate leaves every reader that never loads the other home without the rule: a no-refactor rule cut from a checklist every agent loads survived only in a TDD skill some agents never load. Check who eagerly loads the home that stays.
- **A pointer that widens or narrows its target.** "Pause only for what X admits", where X admits a case the replaced text excluded.
- **Numbers cited elsewhere.** A section, step or criterion number that other files or scripts cite, whose guard note against renumbering was itself pruned. Grep the number's form across prompts and scripts, not only prompts.
- **A script reading the prose's vocabulary.** A bundled script matching labels or headings the edited prompt no longer emits.
- **A tool recipe rewritten from memory.** Check the tool's real parameter shape: separate `matches` entries are OR'd, so splitting two filters made every label probe look like a hit.
- **Two competing templates.** Removing a mode leaves its report template alongside the caller's.
