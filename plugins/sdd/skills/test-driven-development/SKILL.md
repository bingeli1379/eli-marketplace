---
name: test-driven-development
description: >
  Use when implementing any feature or bugfix, before writing implementation code, or when TDD,
  test-first, or red-green-refactor is asked for.
  MUST be loaded when: implementing new features, fixing bugs, writing any production code.
user-invocable: false
---

# Test-Driven Development (TDD)

Write the test first, watch it fail, write the minimal code that passes, then refactor.

**Core principle:** a test you never saw fail has not proved it can catch the bug. Production code counts as covered only once a test for it has been seen **red** and then **green** — this is the invariant, and it is what everything below protects. Code written before its test is not covered yet: write the test, make it fail against the code (revert or disable the behaviour it checks), then restore and watch it pass. Keeping the code is fine; skipping the red is not.

## When to use

Every feature, bug fix, refactor, and behaviour change.

**Exceptions** — ask the user, or, when dispatched under `/apply` / `/quick` where questions are forbidden, decide per `agent-guidelines` → *Spec-Driven Input* and flag the choice in your report: throwaway prototypes, generated code, configuration files.

**One exception already decided upstream:** a **walking-skeleton group** — a task group whose stated job is to prove a cross-layer integration path with placeholder data, explicitly marked `SKELETON:` and scheduled to be replaced by later harden groups. It is a disposable integration probe, not production code. The decision is recorded in `design.md` and visible to the user before implementation starts, so as the implementer you neither choose it nor re-confirm it. See *Walking Skeleton* below; everything outside such a group follows the core principle in full.

## Red → Green → Refactor

### RED — write one failing test

One behaviour, a name that states it, against real code (mocks only when unavoidable — a test that asserts on a mock's call count tests the mock). Derive the expected value from the requirement, never from a run of the code under test, and assert only what a caller can observe: a return value, the error type callers branch on, state read back, an effect on a system outside the code. A private helper or an internal call order fails on a refactor and catches no bug.

### Verify RED — watch it fail

Run the project's own test command (the `verification_commands` entry when one is configured), scoped per *Scoped runs* below. Confirm it **fails** rather than errors, and fails because the behaviour is missing, not from a typo. A test that passes here is testing existing behaviour — fix the test. A test that errors is fixed and re-run until it fails correctly.

### GREEN — the simplest code that passes

Just enough to pass this test: no extra parameters, options, or generality the test did not ask for, no refactoring of other code.

### Verify GREEN — watch it pass

Same command. The new test passes, the other tests still pass, the output is clean of errors and warnings. The test fails → fix the code, not the test. Another test fails → fix it now, before the next cycle; one your change did not cause (it fails without your diff too) is not yours to fix, and goes in your report by name.

### REFACTOR — after green only

- Remove duplication, improve names; keep the tests green and add no behaviour.
- Extract a helper only where this change gives it a second caller — a one-caller helper reads worse than the lines it hides, and a design that described the behaviour did not ask for the function.
- Delete every comment written in RED/GREEN that fails the `agent-guidelines` self-check (*what would a reader get wrong without it?*) — the pull to explain a design decision in code is strongest right after implementing it, so this pass is where those paragraphs go.

Then the next failing test.

## Scoped runs

Unless `config.yaml` sets `scoped_tests: off`, every test run inside your tasks (RED, GREEN, and each fix verification) covers only the tests for the code you changed or added: the configured `unit_test` with the test runner's own selection argument added (a class, file, path or namespace), which is the one addition allowed to a configured command, and nothing else of yours. A scoped run counts only when its output reports at least one test executed, since a selector matching nothing exits 0 on common runners. Do not run the full suite: the orchestrator runs it as the test gate once per review round.

## Anti-pattern: horizontal slicing

**Do not write all the tests first, then all the implementation.** Tests written in bulk verify *imagined* behaviour: they test the shape of things (signatures, data structures) rather than what the code does, pass when behaviour breaks and fail when it is fine, and commit you to a test structure before the implementation has taught you anything.

```
WRONG (horizontal):           RIGHT (vertical, tracer bullets):
  RED:   test1..test5           RED→GREEN: test1→impl1
  GREEN: impl1..impl5           RED→GREEN: test2→impl2
                                RED→GREEN: test3→impl3
```

One test → one implementation → repeat; each test responds to what the previous cycle showed. The first cycle is the **tracer bullet** that proves the path end-to-end before coverage widens. This bites hardest in `/apply`, where an agent holding a whole task group is tempted to batch its tests up front.

## Walking Skeleton (integration probe — a different axis, not an exception to vertical slicing)

**Do not confuse this with the anti-pattern above.** They are orthogonal:

| | axis | what it says |
|---|---|---|
| Horizontal slicing (anti-pattern) | tests vs implementation | never batch all tests, then all impl — go one behaviour at a time |
| Walking skeleton (this section) | across architectural layers | when integration risk is unproven, first prove the whole path end-to-end with placeholder data, then fill each layer in |

A walking skeleton is the *tracer bullet* above widened to the whole system: instead of proving one behaviour end-to-end inside one layer, it proves the **wiring across every layer** before any layer is real. It is chosen at design time (the architect's *Implementation Strategy Selection*, recorded in `design.md` `## Decisions`), not improvised mid-task.

### When it applies

**You do not decide this — `design.md` already did.** The strategy is picked at design time against the criteria in the architect's *Implementation Strategy Selection* (the single authority for that test; Contract-First is the default). If `design.md` does not name Walking Skeleton, this whole section does not apply and the core principle governs every line you write. If it does, the rules below are binding for the skeleton group only.

### Rules inside a skeleton group

1. **No unit TDD for the placeholder code.** The skeleton is a disposable probe; unit tests written against placeholder returns test nothing and get deleted with them. This is the exception named in *When to use* above.
2. **The integration path itself must be proven**, not assumed — the group is not done until the end-to-end path actually runs (a request reaching the UI, an IPC round-trip completing, a signal arriving). Proving it by hand is acceptable; proving it with one end-to-end test is better.
3. **Every placeholder MUST carry a `SKELETON:` marker comment** (e.g. `// SKELETON: replace in harden phase`) — in the **source file's comment syntax**, never in markdown or docs (the completion gate excludes `*.md` precisely so documenting the convention does not trip it). This is what the harden groups and `/complete`'s completion gate locate.
4. **Every `SKELETON:` site MUST have a harden task** that replaces it with the real implementation — and that harden work is **full TDD, no exception**: RED → GREEN → REFACTOR, vertical slices, per rules above.
5. **Residual `SKELETON:` markers mean the change is unfinished.** `/complete` blocks on them. A skeleton that shipped is a bug, not a shortcut.

## Done when

- Every new behaviour has a test that was seen red, then green, for the expected reason.
- The tests in scope pass with clean output (the full suite when `scoped_tests: off`); tests exercise real code, edge cases and error paths included.
- A refactor's pin was green before the first step and after the last, and was shown able to fail (*Refactors*).
- A walking-skeleton group is checked against rule 2 of *Walking Skeleton* instead — "the end-to-end path actually runs"; every harden group and all other work is checked against this list.

## Bugs

A bug gets a failing test that reproduces it before the fix — the test proves the fix and prevents the regression. When the cause is not yet known, load `systematic-debugging` (Skill tool) before writing that test: its Phase 1, *Root cause investigation*, builds the reproduction the test encodes, and its Phase 4, *Fix*, is this cycle applied to the bug.

## Refactors

A behaviour-preserving change has no red phase, so pin the behaviour first: a characterization test, a snapshot, or an old-versus-new output diff that passes before the structure moves and stays green after every step. Type-checking and lint are not a pin. Show the pin can fail once, per the core principle (break the behaviour it covers, watch it go red, restore it). A larger reshape is proven on the real artifact, not on "it compiles".

## Mocks and test utilities

A test that is hard to write usually means the interface is wrong (`codebase-design` → *Principles*, bullet "The interface is the test surface"): fix the shape rather than mocking around it. No test-only methods on production classes — test helpers live in test code. Mock a dependency only after knowing what the real one does, and mirror its full shape; a partial mock passes against fields the real call never returns.
