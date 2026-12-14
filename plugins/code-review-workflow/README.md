# code-review-workflow

Criteria that make a code review quieter. Not a review tool — you keep whatever reviewer you already
use, and it loads these criteria before it starts.

The scope is the stretch between "a pile of changes" and "the few things a person should actually
act on": what is worth reading, and what is worth reporting.

## Install

For [Codex](../../README.md#codex), install `code-review-workflow@eli-marketplace` and put the review routing rule in `AGENTS.md`. For Claude Code, use the commands below.

```
/plugin marketplace add bingeli1379/eli-marketplace
/plugin install code-review-workflow@eli-marketplace
```

## Skills

### `review-criteria` — how deeply to read, and what to report

In Claude Code it has no command, and loads from its description or by name. A built-in
`/code-review` wins the trigger race against it, so on its own it does not fire for a review you
ask for. Add a routing line to your `CLAUDE.md` that loads it by name whenever a review is asked
for — [`examples/global-CLAUDE.md`](../../examples/global-CLAUDE.md) carries one. The sdd reviewers
load it by name themselves.

Two gates, deliberately not symmetric:

- **Gate A — before reading.** Assigns every changed file a reading depth (`skip` / `diff` / `full` / `metadata`)
  so attention lands on the hunks that can be wrong. A misjudgement here lands in the counts as a file
  nobody opened, so the reader can ask for it. Lives in `SKILL.md`, because it is needed the moment
  the skill loads.
- **Gate B — before reporting.** Items are charged by what they cost the reader to settle, not by
  how important they sound. A demonstrated problem is a finding, carrying the input that triggers
  it; something correct but worth changing anyway is a one-line suggestion naming the change, and a
  suspicion you could not demonstrate is a one-line unconfirmed item naming what would settle it —
  written only where confirming it would have produced a finding. The paragraph that argues toward
  a failure without showing one is banned outright — the most expensive thing a review can contain. A misjudgement here lands
  nowhere, so doubt shortens an item, it never deletes it.
  Lives in `gate-b.md`, read at the point of use rather than at load, so it is fresh when the
  findings get written instead of buried under everything read since.

Every suppression, in both gates, carries the condition that makes that suppression wrong — without
it a rule is taste, and it fails quietly. Both gates report what they dropped, so a reader can
disagree. A skip is never a verdict.

The project wins: an always-read / never-read list in the project's own `AGENTS.md` or `CLAUDE.md`
overrides these criteria, and what it overrides is outside what they claim.
