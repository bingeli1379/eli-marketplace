# Changelog

## [3.34.1] - 2026-12-18

### Fixed
- The Playwright best-practices skill now ships its full guide set (locators, fixtures, CI, flaky tests, framework-specific notes and more). Its links into those guides previously pointed at files that were never included.

## [3.34.0] - 2026-12-17

### Added
- `/apply` and `/quick` now run the exploratory tester on their own when a change touches a stateful web flow — a form that saves data, a multi-step flow, totals or quantities, what a role can see, or data shown on several pages. In `/quick` only Medium and Complex tasks qualify. It runs after the E2E tests pass, against an app already running on a local address or one started from your Playwright `webServer` config; otherwise it is skipped and the report says why.
- Its serious bugs go through the same fix-and-recheck loop as other review findings, and later rounds replay those bugs' steps to confirm the fix instead of exploring again.
- The final report gains an exploration result, and lists behaviour nobody specified as questions for you to decide.

## [3.33.0] - 2026-12-16

### Added
- Add an `exploration` lens to `/review`: an exploratory tester clicks through your running local or dev app, without reading the code, to find bugs no spec scenario covers — wrong totals, double submits, pages that disagree with each other. It reports each bug with reproduction steps and evidence, and lists behaviour nobody specified as questions for you instead of bugs. It runs headless through `playwright-cli`, only on a local or dev address unless you confirm otherwise, and never touches actions that cannot be undone.
- The lens runs only when you name or tick it; `all` leaves it out because each run drives a live browser session. When `e2e` runs too, exploration waits for it and is skipped if any scenario failed.
- Add `exploratory` to `/role`, to work with the exploratory tester interactively.

## [3.32.2] - 2026-12-16

### Fixed
- Ask about the big picture first when a change treats several kinds of records differently. `/propose` now shows a category map with a stance for each category and whether a blocked case can be cleared by hand, waits for you to confirm it, and only then asks the detailed questions the map left open.
- Ask first the question whose answer decides which other questions are still needed.

## [3.32.1] - 2026-12-15

### Fixed
- Stop stack specialists from loading `agent-guidelines` a second time when they already have it preloaded, which happened on most dispatches. Specialists from packs that do not preload it still load it.

## [3.32.0] - 2026-12-14

### Added
- Dispatch stack specialists in Codex with the same role instructions and required skills used in Claude Code. Reuse a reviewer for follow-up questions when its context is available.
- Create or resume a change in the selected worktree in Codex and keep commands and agents bound to that checkout.
- Read Codex session logs for worker timings, including review and fix rounds when the job names identify them.

### Fixed
- Keep unrelated staged files out of spec carry commits and preserve the selected change list when completing work in another checkout.
- Use a fresh child for Codex delegation when the parent session cannot share its history.

## [3.31.0] - 2026-12-09

### Changed
- The confirmation message `/propose` and `/quick` show before any work starts is easier to scan. A flow that changes over several steps is shown as two numbered lists, before and after, one step per line. Smaller changes sit in one table with columns for where, before and after.
- Field names and formulas taken from the code are now written out in plain words, with every part of the formula kept, so you can confirm the change without opening the code.

## [3.30.0] - 2026-12-08

### Changed
- `/propose` now opens its first clarification message with one sentence that sums up the whole change, followed by why it exists (drawn from the ticket you handed over and the codebase), what happens if nothing is done, and what will change, shown as the flow before and after. Causes the ticket does not state are marked as not stated instead of guessed. This message is now a normal chat message rather than a question dialog, so timelines and before/after drawings stay readable.

## [3.29.1] - 2026-12-07

### Fixed
- The guide for building your own stack pack now declares the dependency as `sdd@eli-marketplace`. A pack published from another marketplace with a bare `sdd` dependency installed and then failed to load; the guide also explains the cross-marketplace allowlist and adds a checklist to run before publishing.

## [3.29.0] - 2026-12-04

### Added

- Stack packs are found by their name: any installed plugin named `sdd-<stack>` with a `<stack>-engineer` agent joins the workflow, including one you build in your own marketplace or load from a local folder, with no change to sdd. The README has a guide for building one.
- When more than one installed pack can take a task, sdd picks the one that fits the code and shows the pick in the `/quick` plan or the `/apply` report.

### Changed

- Task tags now name the kind of software (Frontend, Backend, Desktop, Game, Database, DevOps) instead of mixing layers and technologies. Python work is tagged Backend, Electron work Desktop, and Godot work Game.
- Each task group stays within one app, so a C# API and a Nuxt server route are never handed to the same agent.
- Acceptance tests are planned for the kind of project: Playwright for web apps, scene-runner tests for Godot games.

### Fixed

- Godot acceptance tests that simulate player input now run with a display (a virtual one in CI), since they cannot run headless.
- Setup and QA recognize a Godot project's own test runner wherever the project keeps it, not only under `tools/`.

## [3.28.2] - 2026-12-03

### Fixed

- Research findings documents name code by its own symbols and paths, not by labels made up while scanning.
- An implementing agent that runs the full test suite no longer tries to fix a test that was already failing before its change; it names that test in its report instead.
- The performance review loads the Core Web Vitals guidance by name, so it no longer follows a link that leads nowhere when the Vue pack is installed separately.
- The Clean Architecture and DDD skills trigger on what you are doing rather than on a recommendation from a tool that is not part of this plugin.

### Changed

- Bundled skills are updated to their latest upstream versions, including the security review skills and the web performance skill.
- Skills whose upstream source was removed or moved keep working from the local copy, and the ones that still have an upstream home are checked against it for future changes.

## [3.28.1] - 2026-12-02

### Fixed

- When you hand over a sample of the output you want (a report, a PDF, a screenshot, a mockup), `/propose` now treats it as the spec: what the sample shows is the default, and it only suggests doing something different where the sample cannot work in your system, saying why.
- Tasks and handoff steps that ask someone to check how a generated document looks now say to check output from the environment that actually ships it, since fonts and locale on a developer machine can make a document look fine there and break once deployed.

## [3.28.0] - 2026-12-02

### Added

- Several changes can now run at once in one repo. `/apply`, `/apply-all` and `/quick` pick where to work before their first commit: on the default branch, or in a checkout where another change's `/apply` already ran, they open a new worktree from the local default branch under `.claude/worktrees/`, on a `<type>/<change>` branch, and switch the session into it. On your own branch they stay put.
- Re-running `/apply` for a change that already has a worktree goes back into it and resumes there instead of starting a second copy.
- A spec that git does not track (for example a globally ignored `feature-spec/`) is moved into the new worktree, so the original checkout keeps no stale copy that would later run again. `/apply`, `/apply-all` and `/complete` look in the repo's other worktrees before saying a change is missing, and tell you where to rerun.

### Removed

- `/apply` no longer cleans up leftover worktrees at the start of a run. It would now delete the worktrees the workflow creates itself; worktrees and branches are never removed or merged for you.

## [3.27.2] - 2026-12-01

### Fixed

- `/setup` no longer writes a `config.yaml` header claiming it is the only project context the workflow reads; the comments now say it is read beside the project's agent-facing docs, that `hard_rules` must never be broken, and that stale paths trigger a warning

## [3.27.1] - 2026-11-30

### Fixed

- `/review` now passes the project's agent-facing docs to its reviewers and fix agents, so a standalone review judges against the same project guides as `/apply` and `/quick`
- A guide that `CLAUDE.md` or `AGENTS.md` links to is now always read when it covers the area being changed, even when it lives under `docs/`

## [3.27.0] - 2026-11-30

### Changed

- Ground every change on the project's agent-facing docs as well as `config.yaml`: the files `CLAUDE.md` / `AGENTS.md` link to, plus guide directories under `.claude/`, are found and passed by path to each implementer and reviewer
- Treat those docs as claims about the code: where a doc and the code disagree, agents follow the code and report the drift
- Read always-read / never-read path lists from `AGENTS.md` / `CLAUDE.md` or the forwarded docs instead of `config.yaml`

## [3.26.1] - 2026-11-15

### Fixed
- An interrupted `/apply` no longer tells you to run `/complete` before the review has run. Progress past implementation is now recorded in `tasks.md`, so a resumed run picks up review and docs where they stopped, and `/complete` waits until they are done.
- Resuming a change with more than ten task groups no longer marks the wrong tasks as done, and a group cut off partway through still ends up as one clean commit.
- Multi-repo changes no longer fail when `/propose` commits its artifacts, and `/apply-all` moves on past a change that needs your input instead of stalling on it.
- Agents from installed stack packs are found reliably, and `/review` no longer fails to start its reviewers.
- A failed flow in a QA smoke run now sends the change back for fixes like any other failure, and security reviews check the dependencies a change adds or upgrades.

### Changed
- There is no longer a shared `feature-spec/specs/` folder. Specs live with each change until `/complete` removes it.

## [3.26.0] - 2026-11-01

### Added
- Engineers and reviewers now follow a rule about where a value belongs. A value used once stays where it is used, instead of being lifted to a class- or module-level field out of habit, which saves nothing measurable and costs the next reader the trip to go find it. Lifting it is still right when the thing is genuinely expensive to build or must be shared to be correct, when it really is shared state every caller has to see, or when the runtime itself pays off for the placement. In a server-rendered Vue or Nuxt app the shared case flips: state at module level is shared across requests, so one person's data can render in another person's page, and it belongs in the framework's per-request container instead. A value already written that way is left alone, and a reviewer no longer raises it.

## [3.25.1] - 2026-10-29

### Fixed
- Review reports from a small `/quick` task no longer get cut off partway through. Each reviewer writes its report to a file and replies with just the verdict and where to find it, so a long report arrives whole instead of losing its last findings to the reply limit.
- A small task `/quick` writes itself now reads the specialist's own notes on your stack, not only the reference catalogues that specialist pulls in. Before, it could apply advice those catalogues give in general - the wrong test framework, the wrong architecture - that the specialist had already overridden for the project in front of it.
- When two reviewers reach opposite conclusions about the same line, the run now settles it on whether the problem can actually happen today, and names the one it set aside in its report. Before, both went to the fix step and could undo each other.
- A reviewer still reading while fixes are being committed is now told what moved and why. Before, it could report another reviewer's decision as a fresh defect of its own.

## [3.25.0] - 2026-10-28

### Changed
- Agents dispatched by `/apply` no longer each rediscover the same codebase from scratch. Whoever goes first writes down where things turned out to live - the file that owns a concern, a convention it had to read the surrounding code to work out, and the places it searched that held nothing - and everyone dispatched after it in the same repository starts with that. The reviewers get the whole set too, as leads they confirm for themselves rather than as coverage they may claim.

## [3.24.2] - 2026-10-28

### Fixed
- Acceptance tests no longer pop browser windows open on your screen while they run. Anything an agent launches now runs headless by default, and the E2E report says which mode the run actually used, so a project whose own Playwright config pins a visible browser is named instead of quietly tolerated.

## [3.24.1] - 2026-10-28

### Changed
- A standalone `/review` now gives every reviewer a file to write its report into, under the plugin's own data directory rather than the repository you are reviewing. Full reports were being returned inside the reply and cut off part-way through, taking exactly the findings you act on. The reply now carries the verdict, the coverage and the path.

### Fixed
- A lens whose report never arrives is now marked as not run in the consolidated review, rather than reading the same as a lens that found nothing. Its findings are never reconstructed from the counts.
- A review that cannot create its report directory now falls back cleanly: every reviewer answers inline with its findings first, and the review says it ran without files. The performance lens is told the same ordering, which it was previously never given.


## [3.24.0] - 2026-10-21

### Added
- `/research` now records why an area is shaped the way it is, but only where someone wrote the reason down: a commit message, a PR or ticket, or a code comment. Each reason names its source. A reason it searched for and could not find goes under open questions, with the places it looked.
- `/apply` and `/apply-all` now list the choices agents made on their own when a requirement was ambiguous, so you can see what was decided for you. Before, those choices lived only in per-agent reports that `/complete` deletes.
- Changing how code is structured without changing what it does now starts from a safety check: a test, snapshot or output comparison that passes before the work starts, stays green after every step, and has been shown able to fail. Type-checking and lint no longer count as proof that behaviour is unchanged.
- Tests are now written against what a caller can observe, with the expected value taken from the requirement instead of from running the code. A test tied to a private helper or an internal call order is avoided, because it breaks when the code is restructured and catches no bug.

### Changed
- An agent no longer turns a failing check green by loosening it: a raised threshold, an added allowlist entry, a skipped test, a baseline regenerated without confirming the new output, or a longer timeout. It fixes the code instead. Deleting the tests of a feature that was removed is still expected.
- After two failed fixes that rest on the same belief, debugging now tests that belief directly before trying a third fix.
- Design review now flags designs an agent is likely to copy into a mess: state with several owners, one task with two supported ways, internals that other modules can import, and two hand-edited lists of the same items.
- The technical writer now cuts sentences that could appear unchanged in another project's docs, and prefers measured values to words like "quickly".

## [3.23.0] - 2026-10-21

### Added
- When a design reads a response from a service it does not own, the architect now has the screen work out values it can compute from what it already receives, such as a page count or a "1-100 of N" caption, instead of reading them from the response. Totals that need the whole dataset are still read from the service.

### Fixed
- An unattended `/apply-all` batch no longer waits for an answer when a worker reports a conflict between the spec and what it would do. It parks that change as paused, like an unresolved question, and moves on to the next one.

## [3.22.1] - 2026-10-21

### Fixed
- Proposals, designs and task lists no longer ask engineers to keep a feature that cannot be connected yet as commented-out code. Such a feature is left as it is or removed, and an agent that is told to keep code commented out raises a conflict instead of following the instruction.

## [3.22.0] - 2026-10-20

### Added
- Implementation and fix agents now run only the tests that cover the code they changed, and the full test suite runs once per review round, alongside the reviewers. On projects with slow suites this removes most of the repeated full runs. Set `scoped_tests: off` in `config.yaml` to keep full runs everywhere.
- A failing full-suite run now keeps the review loop open like a failed QA run, and the loop no longer finishes on a tree the full suite has not run on.
- `scripts/run-timing.py` reports where a finished `/apply` or `/quick` run spent its time: the architect, implementation, each review and fix round, and the slow test commands.

### Changed
- Reviewers are told not to run the project's test suite, since the per-round full run already covers it.
- The TDD skill's "Done when" now checks the tests in scope, and the full suite only when `scoped_tests: off`.

## [3.21.1] - 2026-10-09

### Fixed
- `find-polluter.sh` no longer reports "all tests clean" when its test pattern matches no file. It stops with an error, and its usage shows the `./`-prefixed pattern it needs.

### Changed
- `/apply` has one final report instead of two competing templates, and it now lists review findings that stayed unlocatable through every fix round instead of dropping them.
- Agents that do not load the TDD skill are again told not to refactor or "improve" passing code outside their task.
- Planning, apply and quick point at the file that owns each rule instead of restating it, and guardrails that repeated their own steps are gone. Generated task lists write a test-first task as one task instead of separate RED and GREEN tasks.

### Removed
- The orchestrator's free-form mode, which nothing ran: the orchestrator is only the role the main session takes on during `/apply` and `/quick`.
- The debugging guide's defense-in-depth page, which told agents to validate at every layer and contradicted the rule to guard only at the trust boundary, along with three general tutorials on tracing, waiting and test anti-patterns.

## [3.21.0] - 2026-10-08

### Added
- Planning and research now check git history for files that usually change together but never reference each other, such as a backend DTO and its frontend type, or a stored procedure and its migration. Files the code scan alone misses now get looked at before a plan or findings document is written.
- An agent can no longer call code "unused" or "dead" from an empty search alone. When the code could be reached by its name as a string (reflection, a component or route looked up by name, a stored procedure called by name, a config key), the claim needs that string search too, otherwise it stays unconfirmed and nothing is removed because of it.
- Agents that send a helper out to read code now get back what it scanned and skipped, where each finding is, and the exact search for anything it could not settle, instead of a summary with the gaps hidden.

## [3.20.1] - 2026-10-06

### Fixed
- When an agent needs something installed or changed on your machine to continue (a test browser, an SDK, a desktop app), the workflow now asks you first, and without your yes it reports the check as not run. Before, it could install it on its own, and test browsers opened windows on your desktop mid-run.
- Reviewers now write their full report to the change's `reviews/` folder even when dispatched read-only. Before, a reviewer could read "read-only" as forbidding the file, reply inline instead, and have the reply cut off.
- `/complete` removes a finished change with `git rm` when a repo holds it, so the deletion is staged in one step and every file stays recoverable from history. It no longer stalls when a permission policy refuses `rm -rf`.

## [3.20.0] - 2026-09-23

### Added
- Frontend engineers and reviewers now follow one indentation style for multi-line template comments when a repo's existing comments disagree. A repo whose comments already agree keeps its own style, and a reviewer no longer flags it.

### Fixed
- When `/quick` implements a small task itself, it now loads every skill the matching specialist would have loaded. Before, it could skip the shared agent guidelines, and inline work lost the project-convention and code-comment rules that dispatched work follows.

## [3.19.1] - 2026-09-14

### Changed
- A phase can be skipped, and the run prints one line saying which and why. Review and security are never skipped. Every phase used to be dispatched unconditionally, which the workflow's own cost line had measured at 10 dispatches over 46 minutes for a change of 13 lines.
- `/validate` no longer fails a change over the shape of its prose. A missing file, a broken mapping or a bad checkbox still stops it; a short Why, a long requirement, a missing SHALL or only one scenario now warn and let the work proceed.
- A reviewer declares its coverage by listing what it did not read and why, instead of enumerating every category it did. Silence now means covered, so a clean review is short again.
- An agent scopes its own scan and reports what it left out, rather than being ordered to read the whole project when no scope was given.

### Fixed
- `/validate` demanded an alternative on every decision while `/propose` forbids inventing candidates for a routine one, so no design could satisfy both. Alternatives are checked on high-stakes decisions only.
- The architect was told it had abilities the orchestrator lacks and the orchestrator was told it could not load a skill; neither was true. The split is by role now, and the file inventory is handed over as a starting point the architect may verify and extend rather than a boundary it must not cross.
- Test-driven development no longer tells an agent to delete working code and start over. A test still has to be seen failing before the code counts as covered, and writing the test afterwards and making it fail is now the stated way to get there.

## [3.19.0] - 2026-09-09

### Added
- The architect now writes the design at contract level: the files it creates or touches, the behaviour of each, and the assertions that prove it — never a function, constant or helper inside a file. A name written into `design.md` is built exactly as written, so single-caller helpers the engineer would never have extracted were shipping anyway and passing review as design compliance. Decision records rank the repo's existing mechanism first, and a decision that contradicts a stated Non-Goal is escalated to you instead of quietly decided.

### Fixed
- QA-alone had landed in Phase 2 but three older copies of the rule still ran QA alongside the read-only reviewers — the orchestrator's free-form flows and four spots in `/quick`. Every copy now says review + security in parallel, QA on its own afterwards.
- `/apply-all` demanded a fully clean security and code-review verdict before moving on, while the fix loop deliberately finishes on minor-only findings, so a change with a single minor could never pass its checkpoint. It now uses the loop's own exit. It also re-reads the orchestrator rules for each change rather than trusting a copy from hours earlier, and it stops the batch when a paused change leaves numbered per-task commits behind — the next change's resume would otherwise claim them as its own and skip work that was never done.
- `/setup`'s `保留現有` choice had nowhere to go and fell straight through to writing the file, overwriting the config it had just been told to keep. SCAN still runs; BUILD now writes nothing and says so.
- Two knowledge skills and three workflow steps read their bundled files by bare relative path, which resolves against your working directory and finds nothing; every bundled read now carries its base. The structure check also learned to count that form, so it no longer reports those files as orphaned.
- Agent files disagreed with the pipeline that dispatches them: the performance engineer's description promised load tests and profiling it is never allowed to run, the security engineer forced every unspecified gap to `major` against its own severity table, and `(Security)` / `(Performance)` tasks were described as hardening work for agents that only ever return a verdict. A core agent loading a skill from an optional pack now says what it does when that pack is absent instead of stalling on the load.
- Code comments no longer point at `design.md` for their rationale — `/complete` deletes that file, so the pointer was dead the day the change landed. They point at the ticket or the commit instead, and reviewers stop asking for more comments unless they can say what a reader would get wrong without one.

## [3.18.0] - 2026-09-09

### Added
- A change that wants a feature flag, a global setting, or a config kill switch now asks you first, with the cost attached. Those are cheap to write and expensive to own — someone has to create the key in every environment, sequence the flips, and know which switch retires which half of the change, and none of that is in what you asked for. One measured run proposed three runtime switches across four deployments, each for a sound reason, and you would have first heard about them in the final handoff.
- After detecting your repo layout, the workflow now resolves the actual task paths to the repos that own them and stops to ask when some fall outside the one you are standing in. Detection answers where your working directory is, which is a different question from which repos the change touches: one change whose spec lived in a single repo had four of its five groups targeting three siblings, and the cross-repo half had to be improvised. The branch those sibling repos commit to is part of the same question, since they sit on their default branch.

### Fixed
- QA now runs on its own after the code and security reviewers, instead of alongside them. Proving a guard can actually fail means temporarily breaking the code it guards, so QA writes to your working tree while it runs — and a security reviewer reading that half-applied state reported a real-looking blocker with no bearing on the committed code. Its report now states the resulting gap rather than leaving it implied.
- Three verification steps that were passing on the wrong evidence: a fix is checked against the diff body rather than the file-count summary, which is blind to a BOM or a line-ending flip; a ruling that corrects the design is now carried into the specs QA verifies against; and a baseline reads the command's own exit status rather than a pipeline's, after a typecheck reported as clean turned out to have five errors.

## [3.17.0] - 2026-09-08

### Changed
- `/setup` now records the build and test commands your CI actually runs, instead of a stock default for your stack. A .NET project was handed `dotnet build` while its pipeline ran `dotnet publish -c Release`: the work verified green against the config, reported every acceptance criterion met, and CI rejected the same commit over an analyser the Debug build never reaches. A project with no pipeline still gets the conventional entry points, and a CI command that cannot run on your machine is recorded anyway together with what it needs, so you can trigger it yourself instead of trusting a local command that proves nothing.
- With no config file present, the `/propose` dry-run and `/apply`'s agents used to fall back to reading `package.json` scripts, which finds nothing at all on a project that does not have one — so they verified nothing and said so to no one. Both now fall back to what the project's CI runs.

## [3.16.0] - 2026-09-02

### Changed
- Adding, removing, or upgrading a dependency now regenerates the lock file and commits it together with the manifest. Changing only the manifest left the lock describing the old dependency tree, so a clean install from that commit failed and the next person picked up an unrelated lock diff on their first build. Where the install genuinely cannot run, the agent now says so instead of committing half the change.

## [3.15.0] - 2026-09-02

### Changed
- A find-and-replace change no longer treats every grep hit as something to change. Each match is classified by the construct it actually sits in first, and the ones that turn out to be something else are recorded as excluded with a reason. This was shipping real bugs: a label rename swept a string that also appeared in a country dropdown, renamed a country, and the acceptance criterion — a count copied from the same sweep — verified green on the way out, because the number already had the mistake in it.
- The pattern for such a sweep is now taken from the construct rather than from whatever one file's formatting happened to look like, so the same thing laid out differently is still found. That is also what finds a second copy of the same mechanism living in another module or repo, which the first copy's string never will.
- A verification is now written as an assertion on the thing that produces the value wherever that is possible, and only what genuinely emerges from rendering stays a look. One change had asked for twelve separate environment visits to confirm a label that six classes emit; one assertion covers all twelve, in the repo, on every future run.
- Judging whether something *looks* right is now the user's, and it goes in the handoff section instead of becoming a numbered task. An available environment does not change that — an appearance judgement closes on somebody's eye, not on evidence — so the task list stays entirely completable and a layout requirement covered by a handoff bullet no longer fails validation.
- Before recording a task as unrunnable because the environment cannot be reached, that has to be measured once and the response quoted. A run had called ten verification items unreachable for its whole duration and only tested it at the end when asked; the conclusion held, and nothing before that had earned it.

## [3.14.0] - 2026-09-02

### Added
- A change's task list no longer mixes in steps you have to run yourself. Deployments you trigger, approvals you give, credentials only you hold now sit in their own `交付後由你執行` section at the end, as plain bullets. `/apply` stops counting them, so a finished change reads as finished instead of 13/18 with five boxes nobody could ever tick, and `/complete` prints that list to you before it deletes the change folder.
- When a third-party service cannot be reached from your machine, an agent no longer abandons the whole task to save one missing value. It builds the real code path against a stub, tests it, and hands you the single swap to make — the credential or endpoint — plus how to check it worked. The stub is always visible as a stub and never reported as a verified integration.
- `/apply` now tells you what the run cost: how many agents it dispatched, how long it took, and how big the resulting change was. Nothing is skipped to make that number smaller; it is there so a run that spends an hour on a dozen lines is visible instead of invisible.

### Changed
- Deciding whether a change deserves the full spec flow now looks at how much code it actually writes, not how many tasks it lists. Verification steps and "do not touch this" notes inflated the count, so a version bump that produced one commit of 13 lines cleared the threshold and ran the whole pipeline — ten agents over 46 minutes. Work shaped like that is now pointed at `/quick` up front.
- A rollout plan is written once, in the handoff section, as the steps you actually take. The design document keeps only why that order was chosen, so the sequence no longer exists twice with two copies free to drift.

## [3.13.0] - 2026-09-01

### Added
- Implementation agents now do what reviewers already do: the full report goes into the change's `reports/` folder, and the reply carries just the `DONE:` lines and the path. Four such reports on one run came back cut off mid-table, each costing a round-trip to ask for the missing half — the test counts and command output the run is actually judged on. `/apply` commits `reports/` together with the task list so the evidence survives the cleanup, and it re-reads the folder for groups a resumed run never dispatched. `/quick` writes no files, so its agents put the evidence at the top of the reply instead.

### Changed
- A task whose verification never actually ran now stays unchecked, with a note on what was and was not established. Before, a run whose code all landed could tick a check the environment could never reach — a uat step, a command nobody executed — and `/complete` reads a checked box as done. It also names the one task shape that looks runnable where it sits and is not: one whose premise a later group sets up, which fails for the wrong reason if you run it early.

### Fixed
- `/complete` no longer deletes a change directory that no commit holds. It reads the directory's state first and asks you before removing it. In multi-repo the planning folder sits outside every repo, so nothing ever committed it, and a plain delete took the whole run's record with it: the measured results, the tasks marked un-executed and why, and the places the design turned out not to match the code. Reviewer reports are exposed in every mode too, since a clean review round has no commit of its own to carry them.

## [3.12.0] - 2026-08-31

### Added
- Reviewers now write their full report into the change's `reviews/` folder and reply with just the verdict and counts. Long reviews used to get cut off mid-finding, losing exactly the part that decides what happens next — three of six reports on one run came back truncated.
- The design step now has to show its working when it claims it found everything. "Five places", "the only caller", "13 files" — a number cannot be re-checked, so it hands you the search instead, follows every hit one step further out, and separately sweeps the code that is attached rather than called (validation attributes, filters, middleware), which tracing from an entry point can never reach. On one run that gap shipped a design naming five character-set tables where a single search finds seven, and missing the one that runs first.

### Changed
- A fix that only touched test files no longer buys another full review round. Nothing a re-review could find lives in a test-only change, and one measured round over 50 lines returned a single minor finding. Fixes touching real code still get the round.
- The QA and architect agents no longer carry Playwright and DDD guidance into every dispatch — they load it when the work actually needs it. That is 25KB and 11KB per dispatch, spent on repos with no browser tests and on changes that add no domain model.

## [3.11.2] - 2026-08-29

### Fixed
- `/quick` and `/apply` share a front half that had drifted apart. They now run the same order: grounding before pre-lint, config read once, and a run missing its spec artifacts bails out before pre-lint can leave a stray cleanup commit behind. `/quick`'s pre-lint also moves to the background, so it no longer makes you wait.
- The pre-lint gate staged every changed file. It could sweep an uncommitted task-list update into the lint cleanup commit, leaving the checkbox commit with nothing to record and making a later revert of the lint churn take your task state with it. Both gates now stage only what lint actually touched.
- Two reviewer rules lived only in `/quick`, so `/apply` and `/review` dispatched reviewers without them. All three now get the same rules.
- `/apply-all` pointed at the wrong step for the multi-repo config rule.

### Changed
- The architect is now told to anchor each operation to an existing implementation in your codebase on every dispatch, not just during `/propose`. The three rival designers in design-it-twice get it too.

## [3.11.1] - 2026-08-27

### Changed
- A re-review after fixes now reads the fix range and what depends on it, instead of cold-reading every changed file again — and a round that came back with only minor findings ends there rather than spending three more reviewers on it. Review rounds finish sooner and cost less.
- Every reviewer now rates findings `blocker` / `major` / `minor`. Security reviews used to report Critical/High/Medium/Low, which the fix loop could not act on: a finding rated "High" matched none of its branches, so it could pass through without buying the extra review round it deserved. Capacity checks keep their own SAFE / RISKY / WILL NOT SCALE verdicts, which are a different thing from severity.
- Reviewers now state which range they covered, and give one line per clean category instead of a paragraph each — a review of part of a change can no longer read as a review of all of it.
- Phase 1 writes a single checkbox commit after the last group instead of one per group, so feature commits are no longer interleaved with bookkeeping ones.
- Documentation is written on a stronger model tier. The previous pairing declared an effort level that its model does not support, so the setting never applied.

### Fixed
- The fix loop could reach a state it would neither exit nor pause: three rounds ending with a newly unbounded data path still standing, and no blocker or major alongside it, left no defined path forward. Every condition that keeps the loop open now also stops it.
- Reviewing the same code no longer re-reads the same diff once per finding — one read per fix now covers all of them, with the same checks applied.

## [3.11.0] - 2026-08-24

### Added
- `/sdd:quick` now finishes with a time breakdown — the total, plus how long the scan, the implementation, and the review rounds each took — so a run that felt slow shows you where the time actually went.

### Changed
- Engineers no longer add validation to values that cannot vary while the program runs. Where a check belongs now follows where the value comes from: something written into the code gets none, configuration is checked once at startup, and only input arriving from outside the trust boundary is validated. Reviewers follow the same rule, so a missing check on a non-boundary value is no longer raised as a finding and no longer costs a fix round adding dead code.

### Fixed
- `/sdd:quick` brings in a fresh set of reviewers for each round rather than going back to the previous ones. A reviewer still holding its own earlier verdict leans toward confirming its finding closed instead of re-opening what it had already called clean.

## [3.10.2] - 2026-08-23

### Changed
- A fix no longer costs a full round of every reviewer regardless of what it was. What was found decides it, the way the rest of the workflow already worked: something serious earns a fresh look from everyone, a minor point ends the loop once fixed and checked. A re-review also goes back to the reviewer that raised it rather than starting a new one, so it keeps everything it had already read.

### Fixed
- A fix is no longer accepted on the agent's word — its diff is read first, because an agent reporting success over a passing test suite can still have closed only part of what was found.
- Questions that can only be answered in another repository are settled before a reviewer is dispatched. A reviewer sees only the repository it was given, so those came back unanswered every round no matter how many rounds ran.
- A reviewer is no longer handed a claim nobody checked. A wrong premise in its instructions spends its attention correcting the dispatcher instead of reading the change, and can steer the whole review.
- A review that leaves out a finding's severity, or says nothing about a category it was asked to cover, goes back to the same reviewer instead of being accepted as it stands — a verdict with no severity cannot decide whether the work stops.

## [3.10.1] - 2026-08-23

### Fixed
- Reviewers now report in Traditional Chinese, with code, identifiers and quoted snippets left as they are. The dispatch never said which language to use, so a reviewer followed the English of the prompt it was handed instead of the language the rest of the workflow speaks.

## [3.10.0] - 2026-08-23

### Added
- Reviewers now pick up your project's own review criteria before they read anything. Where a `review-criteria` skill is installed, the code, security and QA reviewers load it and follow it — how deeply to read each changed file, what clears the bar for being written down, the shapes items take, and the counting lines that show what got skipped and suppressed. Where it and sdd's own rules overlap, yours win: `/review` stops rewriting a criteria-shaped report into its own template and keeps only the frame around it, which carries the cross-reviewer facts no single reviewer can see. Two things stay with the dispatcher either way — which files a reviewer owns, and merging duplicates across reviewers. With no such skill installed nothing changes, and the run says so in one line so the two cases stay apart.

### Fixed
- The consolidation pass no longer reports a reviewer's suggestions and unconfirmed items as "could not be located". Only findings carry a code quote, so only findings are anchor-checked; the other kinds pass through to their own sections, and the unlocatable count stops being inflated by items that were never lost.

## [3.9.0] - 2026-08-23

### Added
- Code review now judges a change against the history of the lines it touches, not just the code as it stands. A commit that quietly undoes a guard, a workaround, or an ordering someone put there on purpose used to read as clean — the reviewer now reads the blame and the commit behind those lines and flags the reversal, naming which commit it undoes and what that commit was for. Rules written in the code's own comments count the same way: break one and it is a blocker, with the comment quoted back at you. It also no longer runs your build, typechecker, or test suite to reach a verdict — those belong to CI. This applies everywhere the code reviewer runs: the standalone review and the review pass inside `/apply` and `/quick`.

### Fixed
- The standalone `/review` was the one place its reviewers ran without the coverage rules, so each could report whatever caught its eye — and a review that skipped a whole dimension looked exactly like one that found nothing there. They now carry the same enumeration requirement the other workflows already imposed, one copy per agent so a review split across many files takes it into every part, and each section of the report opens with what that reviewer actually examined.

## [3.8.2] - 2026-08-22

### Fixed
- Updating a bundled skill from upstream now brings its example files across too. A skill that ships ready-made example manifests alongside its guidance used to arrive pointing at files that were never copied, so following it led nowhere.

## [3.8.1] - 2026-08-22

### Fixed
- `/role` finds a specialist through the routing table rather than through its own copy of the role list, so a newly registered stack pack is offered straight away instead of after someone remembers to update a second list.
- The description check no longer warns about a command-only skill. Such a skill has no trigger phrase to write — the command is the trigger — so it was being told to add wording that would have done nothing.

## [3.8.0] - 2026-08-06

### Added
- Code review now catches free-text input landing in a fixed-width place — a database column, a fixed upstream field — and reports the real width it has to fit, instead of suggesting a cap someone guessed.
- Quick mode now points you at the full spec flow for batch writes, mass updates, migrations and backfills. It never asks how much data or how long the request may run, and those two answers decide the whole shape of the thing.

### Changed
- When asked how much data is involved, the question now comes with what breaks at which size and what would be built differently — so an answer is possible even when the row count is not something you know. It also asks for the number the machine ends up holding, which is what a query fans out to, not the rows you upload.
- A size answer now has to show up in the design: the execution model it picked, the mitigation it forced, or a risk written down as knowingly accepted with the size that trips it. A ceiling recorded and then ignored used to leave the design reading as scale-aware while nothing consulted it.
- Security review works out who can actually reach an endpoint before judging it, and needs a named attacker on a real path. Internal admin surfaces stop collecting length caps, branches and tests on fields nobody can abuse — while anything crossing a trust boundary keeps its full severity everywhere.

## [3.7.0] - 2026-08-05

### Added
- After a fix round, the fix is now checked against the finding it was meant to close before the round is accepted. A fix agent can address part of a two-part finding, report everything done in good faith, and leave the tests passing — nothing else in the run could see that, because the tests were green beforehand too.

### Changed
- A review round no longer repeats just because minor findings came back. Minor items get fixed and recorded, and the loop ends; only a blocker, a major, a failed test run, or a critical capacity regression buys another full review. Previously two minor notes could cost a third round of three reviewers that found nothing.
- Code comes back with far fewer comments. When the work is driven by a design document, its reasoning was being copied into the source as paragraph-long comments — and the review praised that as thorough. The reasoning now stays in the design document, the code carries a line naming the constraint, and the review flags the bloat instead of crediting it.
- Task groups are now checked for being too small as well as too large. Several three-task groups each cost a full agent hand-off and a re-read of the design, so adjacent small groups covering one concern are merged.

### Fixed
- Work is no longer lost when a check cannot finish. An agent that had completed and verified its edits sat waiting on a test suite whose database had died, then ended its turn with everything uncommitted. Commits now land before verification, a stalled command is treated as a lost dependency rather than something to keep waiting on, and bringing up missing services is not the agent's job.
- Names and values in specs, designs and documentation are read from the code that declares them. One invented level name in a design example travelled into every task instruction, into test data, and finally into operator documentation as a sample file that would be rejected on upload.
- A rule saying "this project never does X" is no longer concluded from a search that cannot see X, and an empty capability folder left by a renamed spec is now reported instead of silently skipped.

## [3.6.1] - 2026-08-04

### Fixed
- `/sdd:review` opened by saying it never dispatches implementation or fix agents, while its own follow-up step says to always dispatch the owning specialist when you ask for a fix. The exception is now written into the rule, so a fix you asked for does not read as forbidden.
- Recovering from an interrupted run no longer decides on its own whether to keep a leftover worktree. It checks each one for uncommitted or unpushed work first; clean ones are removed, and anything holding work stops the run and is shown to you with what is in it.
- In no-git mode, the file the workflow actually reads at start-up described the run as "read-only where possible" and listed only commits as skipped. Everything runs — artifacts are written and code is implemented as usual — and exactly four git steps are skipped.
- Several workflow-command descriptions were summarising what they do instead of when they apply, which is how the wrong one loads or a summary gets followed instead of the actual steps.

### Changed
- The plugin is labelled **SDD Core** in the plugin list, and the optional add-ons are called stack packs, so the family reads as one set instead of eight unrelated entries.

### Removed
- The internal skill-authoring guidelines are gone. Nothing loaded them, the description competed with another skill's trigger, and the checks that enforce them still run from the script.

## [3.6.0] - 2026-08-01

### Added
- Before implementation starts, you are told when the spec looks old — how long since it was last touched, and which of the files it says it will modify are no longer there. It only warns and keeps going, so an out-of-date plan surfaces before the agents work from it rather than after.

### Fixed
- Across several repos at once, your project rules never reached the agents doing the work. The workflow looked for one settings file at the top folder, but settings live inside each repo, so agents were given nothing — including the rules you marked non-negotiable. Each agent now gets the settings of the repo it is working in, and the same fix applies to the pre-run formatting pass.
- In a folder that is not under version control, a run could hang forever: agents were told to skip the "task finished" report along with the commits, leaving nothing to signal completion. The report is now always sent.
- Finishing a change could be blocked by unfinished placeholder code that belonged to a *different* change you had in progress. Ownership is now worked out from the change's own history, and when that cannot be established with confidence the workflow says so instead of guessing.
- Several instructions contradicted each other and could send a run either way: the spec check called every advisory note a blocker, the proposal step both required and forbade asking follow-up questions one at a time, and the batch runner disagreed with itself about when it inspects your folder layout.

### Added
- Every review finding now quotes the code it is about, so you can see exactly what it means without going looking — and when the quoted code is nowhere to be found, the finding is flagged as unlocatable instead of being acted on. Previously a finding whose line number had drifted could send the fix step off to change the wrong piece of working code.
- Reviewing a large area no longer means one reviewer skimming most of it. The work is split into module-sized pieces reviewed in parallel, each one seeing the full file list so it does not mistake a file another reviewer is handling for a broken one.
- Review findings are consolidated before you read them: a finding the code plainly contradicts is dropped (with the contradicting line shown, so you can overrule it), one problem reported by several reviewers or repeated across many files becomes one item, and the counts are always shown. Findings it cannot disprove are kept — the filter only removes what is demonstrably wrong, never what is merely minor.
- `/review` now works with no target at all: it reads the git history to find where the code is being changed most, hunts for the places that actually resist being worked on, and hands back a ranked shortlist of what is worth fixing — for when you know something is rotting but not where.
- Code review gained two axes: a baseline set of code smells that applies even to a project with no written conventions (your project's own conventions always win over it), and a walk through the spec's requirements one by one — which catches a requirement nobody implemented, something a diff-based review structurally cannot see.
- `/propose` now checks the flow you describe against the actual code before designing, asks you the questions whose answers would change the design instead of guessing, and — when a change defines an interface others will depend on — sketches rival shapes before committing to one.

### Changed
- Reviewing a big directory no longer starts by asking you to narrow it down; it splits the work instead and just tells you how many reviewers it is spending.

### Added
- **Walking Skeleton**: for a change whose integration path has never been proven — a new external system, a data flow with no precedent in the repo, an SSR/IPC/cross-process boundary — the architect can now choose to wire the whole path end-to-end with marked placeholders first, then fill in one layer at a time. Contract-First stays the default; this is only offered when the integration risk is real, and `/complete` refuses to finish while any placeholder is still in the code.
- **`/research <area>`**: a read-only pass that explains how part of a codebase works and writes it to a document you can hand to someone else — entry points, the flow as a chain of named symbols, existing patterns, dependencies, real test coverage, risks, and the questions it could not answer. It never changes code and never proposes a plan; if the area is small enough that a conversation is cheaper, it says so instead of writing a file.
- Maintainers can now see what changed upstream in a bundled skill that was customized locally (`update-skills.sh --drift`), instead of losing sight of the original once it diverged.

### Changed
- The test-driven-development guidance is 50 lines shorter with nothing removed, so every task that loads it costs less context.
- Several bundled skills were refreshed from their upstream sources, and six that had diverged too far to sync are now maintained here — including the debugging skill, whose local version asks for several ranked, falsifiable theories before you start testing rather than committing to the first idea.

## [3.3.0] - 2026-07-12

### Added
- Changes that alter a data format or an API / event / database contract are now checked on both sides of every boundary: the workflow flags a backend call that breaks because the frontend now sends a value in a new format, and an API or schema change that breaks the code consuming it — before the change ships.
- Planning and review now guard three common production risks: a schema change must come with a data backfill and rollback plan; an operation that can be retried (a payment, a webhook) is flagged when running it twice would double-charge or duplicate; and a new endpoint or job is flagged when it lacks the logging the rest of the code already has.

### Fixed
- Resuming an interrupted implementation run no longer re-does work that was already committed, and no longer marks a half-finished group as complete.
- Batch-completing changes no longer deletes a change that was never implemented — it is kept and reported instead.
- Batch-applying several changes now skips one whose prerequisite failed, instead of building it on top of missing code.
- The workflow now behaves correctly in a folder of multiple repos and in a directory with no git, instead of assuming a single git repo.

### Changed
- Design and review adapt better to non-web projects: the architect tailors its output to game, desktop, and data-pipeline stacks rather than assuming a web API, and the frontend checklist no longer assumes a specific store library or that every language file must carry every translation key.

## [3.2.0] - 2026-06-24

### Changed
- New code now matches how your project already does each thing. Data access, dependency injection, class structure, and file placement are mirrored from the existing code for each operation, instead of just copying the nearest similar feature. This holds even when a change restructures existing architecture — the case where new code used to drift toward a generic style.
- Performance reviews now catch out-of-memory (OOM) risks exhaustively. Every place that loads an unbounded amount of data into memory is flagged with a clear "will it scale" verdict, across any language — not only .NET and Python. When the real data size is unknown, the review asks for it rather than guessing.
- Reviewers and engineers reason more deeply (higher effort) for more thorough analysis and implementation.

## [3.1.0] - 2026-06-22

### Added
- New `codebase-design` skill that gives the architect and reviewers a shared vocabulary for shaping module interfaces — small surfaces over deep implementations, clean seams, and testability — so designs and reviews judge interface quality consistently.

### Changed
- Debugging now leads with building a tight, repeatable reproduction loop and weighs several ranked theories instead of committing to the first guess, making root-cause hunts faster and more reliable.
- Test-first guidance now steers you away from writing every test up front, toward one-test-one-feature increments that catch real behaviour.
- When applying review feedback, agents verify suggestions against the code, push back on incorrect ones, skip building unused "complete" versions, and ask for clarification instead of guessing when a comment is unclear.
- The .NET-specific error-handling, caching, resilience, and authentication skills moved into the `sdd-dotnet` pack; install that pack to keep them.

## [3.0.0] - 2026-06-19

### Changed
- Language specialists now ship as optional packs. The Vue, .NET, Python, Godot, Electron, database, and DevOps engineers — and their stack-specific skills — moved out of this core plugin into separate `sdd-<lang>` packs. Install only the stacks you work in; the core keeps the workflow commands, orchestrator, architect, reviewers, and shared skills. Installing any pack pulls in core automatically.
- When a task needs a language pack you have not installed, sdd now runs the work with a general-purpose agent and tells you which pack to install for full specialist quality, instead of failing.

## [2.7.0] - 2026-06-19

### Added
- Godot game development support — you can now build Godot 4.x games (GDScript-first, and C# where the project uses it) through the full spec-driven pipeline. Adds a dedicated game engineer that follows Godot's scene/node composition model, plus a library of Godot skills covering architecture, testing, the C# track, and 2D game systems. Code review and acceptance testing adapt to Godot on their own (headless scene tests instead of a browser, Godot-specific anti-pattern checks), and `/setup` recognizes a Godot project automatically.

### Changed
- Simplified how agents flag missing information: the separate "UNKNOWN" signal is folded into "NEEDS", so there is one clear way an agent pauses for a fact it cannot obtain.

### Fixed
- The orchestrator now finds its role definition reliably across different install locations, so `/apply` starts correctly in setups where it previously could not.

## [2.6.0] - 2026-06-18

### Added
- `/propose` now suggests the lighter `/quick` path when a change is too small to justify full spec ceremony, so you don't over-plan a trivial task.

### Changed
- Implementing a change (`/apply`) now runs as one continuous line of work on a single branch instead of parallel copies — eliminating merge conflicts and divergent working trees, making larger implementations more predictable.
- `/quick` now handles small tasks directly with the right specialist knowledge loaded, instead of spinning up a separate agent first — faster turnaround on trivial and simple changes.
- Design planning now scales its depth to the stakes of the change: lighter for low-risk work, more thorough where the risk is higher.

### Fixed
- `/apply` no longer stalls or wrongly gives up when a background worker goes quiet — it confirms real progress against git history and continues reliably.

## [2.5.2] - 2026-06-17

### Changed
- When a proposed change involves an irreversible or destructive action (bulk deletion, mass external updates, data purges), the design now defaults to the safe path — dry-run / preview / explicit confirmation — with the destructive behavior as a conscious opt-in, encoded in the API contract from the start instead of left to a later review pass.

## [2.5.1] - 2026-06-16

### Changed
- Agents now favor the simplest solution that fits your codebase — reaching for the standard library, a native platform feature, or a dependency you already have before writing new custom code, and not pulling in a new dependency for something a few lines can do. This always stays subordinate to your project's existing conventions: a leaner-but-unfamiliar pattern never replaces how your code already does the same thing, and correctness, security, and accessibility are never traded for brevity
- Code review (and the `/review` quality lens) now also flags over-engineering — reinvented standard-library code, dead abstractions, needless dependencies — and tells you what to delete, while leaving alone the layers your architecture actually requires

## [2.5.0] - 2026-06-11

### Changed
- **Breaking:** `/sdd:init` renamed to `/sdd:setup` to stop colliding with the native `/init` command in the slash-command picker. Update any saved command references or notes — the behavior is unchanged (it still generates `feature-spec/config.yaml`)

### Fixed
- Shared plugin-root references (`repo-topology.md`, `company-conventions.md`) are now addressed via `${CLAUDE_PLUGIN_ROOT}/...` so they resolve in the installed location. They previously used a wrong/relative path (`plugins/sdd/...` or bare `(in the plugin root)`) that did not resolve at runtime, which could break multi-repo topology detection and the pre-lint skip rules

## [2.4.0] - 2026-06-06

### Added
- Agents now stop and ask instead of guessing. When implementing or reviewing a change depends on a fact that isn't in your code or the brief — a live production setting, a value owned by another service, the current state of your infrastructure — the agent flags exactly what it needs instead of inventing a plausible-looking answer, and the workflow looks it up and resumes the agent right where it paused. Planning gathers these facts up front; implementation catches anything that slips through. Works with whatever lookup tools your setup already has, and needs no configuration.

## [2.3.0] - 2026-06-06

### Added
- `/review` — review existing code, a diff, an API, or a stored procedure on its own, by lens (quality / security / performance / end-to-end); the right reviewer is chosen from what you point it at, and it only reports findings — it never edits or commits
- `/role` — turn the conversation into any specialist persona (architect, an engineer, a reviewer, …) and work with it interactively, running on your session's model instead of the agent's lighter dispatch tier
- Performance review now spans the whole stack — backend APIs, SQL / stored procedures, and Python data pipelines, not just the frontend — and adds a data-scale capacity check ("will this pull of N rows hold up, and how much can it pull?") that runs automatically when a change touches an API or database

### Changed
- Specialist agents now load only the skills a task actually needs (the rest load on demand), so each dispatch runs leaner and cheaper

## [2.2.0] - 2026-06-05

### Added
- Agents now ship with knowledge for more stacks out of the box — Kafka consumers (delivery semantics, offset commits, idempotent processing, dead-letter handling), legacy ASP.NET (.NET Framework / WebForms / MVC5), and MongoDB schema design & query optimization — so they produce sound work on these without extra guidance

### Changed
- Every engineer agent now detects your project's actual stack (framework, data store, CI) and follows it, using its built-in defaults only as a fallback — so it fits a Vite SPA, a Vue 2 app, a legacy .NET Framework service, or a MongoDB repo instead of forcing one template
- The Python agent is no longer tied to one codebase's helpers and layout — it now adapts to any FastAPI / data / ML project's own conventions
- The DevOps agent picks the CI system from your repo (GitLab CI or GitHub Actions) instead of always assuming GitHub Actions
- Code review and security review now cover Python projects, not just Vue/Nuxt and .NET

## [2.1.1] - 2026-06-04

### Changed
- During `/apply`, the workflow now always hands each task group to the right specialist agent and runs the full review and security checks — it will no longer take shortcuts and do the work itself, even for small or hard-to-test changes, so every change gets the same quality pipeline

## [2.1.0] - 2026-06-04

### Added
- On a project that ships its own repo-knowledge skill, the implementation agents now pull in that repo's context — its responsibility, dependencies, and conventions — before writing code, so generated work fits the target repo instead of a generic template, with no extra setup from you

## [2.0.0] - 2026-05-30

### Changed
- **Breaking:** workflow commands dropped the `esdd-` prefix — use `/sdd:init`, `/sdd:propose`, `/sdd:validate`, `/sdd:apply`, `/sdd:complete`, and `/sdd:quick` (previously `/esdd-init`, etc.). Update any saved command references or notes
- The scope confirmation shown before implementation now presents each change as a "before → after" view: simple swaps stay on one line, and only changes that ripple through several steps expand into a full flow. Easier to scan and approve at a glance than the previous two-section layout
- `config.yaml` is now the single source of project context. `/init` produces only `config.yaml` (tool commands plus an architecture baseline) and the workflow no longer reads your project's own README or docs, so what the agents rely on is explicit and in one place

### Added
- Multi-repo support: run the workflow from a folder containing several independent repos. Planning lives at the top level, each task group is tied to one repo, cross-repo changes are ordered contract-first, and QA checks the seams between repos
- Generated changes now mirror your existing code — the planner finds the nearest similar file and follows its data-access, query, structure, and naming conventions instead of inventing a new style
- The planner now serializes any two task groups that touch the same file, preventing the parallel edits that previously collided during implementation

### Removed
- **Breaking:** `/init` no longer generates `context.md` or `knowledge.md`, `/complete` no longer extracts knowledge, and the separate knowledge-audit step is gone. Project context is now fully captured by `config.yaml` — delete the old files if you have them

## [1.16.8] - 2026-05-16

### Changed
- `/esdd-propose` and `/esdd-quick` scope confirmation now splits the contract into two sections — **變更清單** (what gets added / replaced / removed, grouped by concept) and **流程鏈** (how a user flow or refactor cascade traces through downstream consumers). Format / shape changes must trace every downstream consumer (CSS classes, asset filenames, string comparisons, etc.) and new-feature flows must end at a user-visible terminal state. Catches the "missed downstream consumer" class of bug that previously only surfaced at Phase 2 review

## [1.16.7] - 2026-05-10

### Changed
- `/esdd-init` SCAN report now collapses high-confidence detections into a single summary line and only lists items that need your eyes (medium / low confidence). Reports stay under one screen instead of sprawling across a 13-row table
- `/esdd-propose` scope confirmation replaces the seven-section block (In-Scope / Out-of-Scope / Assumptions / Unknowns / NFR / Approaches / Recommendation) with a chain-form view (`A → B → C`) that shows the change as a flow you can read like a diff. Approaches collapse to one line when there is no real trade-off, and the follow-up Scope Contract uses the same compact form
- `engineering-checklist` replaces the vague "respect the existing codebase" principle with a concrete directive: open a sibling file and mirror its style before writing new code

## [1.16.6] - 2026-05-02

### Added
- `frontend-checklist` adds a public API boundary rule for JS/TS library/plugin authoring: frontend agents now declare narrow TS types on the public surface so TS callers get compile-time constraints, and add runtime guards that emit `console.warn` with a documented fallback when JS callers (or `as`-casted code) pass wrong types. Keeps host apps alive instead of throwing when input slips through the type contract

## [1.16.5] - 2026-05-01

### Changed
- `/esdd-init` confirmation prompts (Phase 0 keep/regenerate, gap-filling questions, knowledge candidate selection) now render in Traditional Chinese to match the rest of the conversation. The previous refactor accidentally left these strings as the literal English from the skill template
- `/esdd-init` knowledge candidate review now shows a short Traditional Chinese summary alongside the original English claim, making it faster to skim before deciding what to keep. `knowledge.md` content itself still gets written in English so downstream agents read it consistently

## [1.16.4] - 2026-05-01

### Changed
- `/esdd-init` asks fewer questions — only when AI truly cannot infer a section (no README, single source dir, no CLAUDE.md). Medium-confidence guesses now write the draft directly; edit the file if anything is off
- `/esdd-init` batch decisions (knowledge candidate selection, audit findings) use clickable checkboxes instead of typing index lists like `C1,C3,C5` or `A1-A3`. Falls back to mode-based options when there are 5+ items
- `/esdd-init` recognises config-only and docs-only repos (plugin marketplaces, doc sites, etc.) and stops asking about tech stack / lint / verification commands that do not apply
- `/esdd-init` knowledge candidate sources pruned to high-signal only — `.env.example`, informational code comments, and named-symbol historical rules from `CLAUDE.md` / `AGENTS.md` (kept only when the named symbol still resolves in code). README, package.json scripts, and vague historical rules are dropped to reduce noise

### Fixed
- `/esdd-init` batch question no longer fails when only one knowledge candidate or audit finding survives — single-select Apply/Skip fallback added so the question UI satisfies its 2-option minimum

## [1.16.3] - 2026-04-27

### Fixed
- The project context that `/esdd-init` generates (`context.md` and `knowledge.md`) is now actually used by `/esdd-propose`, `/esdd-apply`, and `/esdd-quick`. The architect agent receives the full project map and operational gotchas when designing changes; every implementation agent receives them when writing code. Hard Rules from `context.md` are treated as non-negotiable invariants and Gotchas from `knowledge.md` as binding constraints — previously these files were generated but never read downstream, so the time spent curating them was wasted

## [1.16.2] - 2026-04-26

### Fixed
- `/esdd-init` no longer references the non-existent `/esdd-knowledge-bootstrap` command in its skill prompt or in the generated `knowledge.md` footer — following those instructions previously produced "Unknown command". Skip rules for `HACK` / `FIXME` / `XXX` markers are reframed as "unresolved TODOs, not stable knowledge"; ongoing knowledge accrues through `/esdd-complete` after each change
- `qa-engineer` now preloads `engineering-checklist` via frontmatter, restoring the verify-before-commit gate that was inadvertently dropped during the recent agent frontmatter refactor

### Changed
- `/esdd-init` self-audit now catches half-rotten pointer patterns like `8 subdirs in this path (banners, games, ...)` before writing `context.md` — the count and the inline list both rot, so the audit strips the parenthetical and keeps just the pointer. The `context.md` template's editing rule #3 also calls out parenthetical enumeration variants explicitly, not just `incl. X / Y`

## [1.16.1] - 2026-04-26

### Added
- `/esdd-init` now audits existing `knowledge.md` entries when re-run — verifies every `path:line` citation still resolves, re-reads the snippet to confirm the claim still matches the code, and grep-tests for contradicting branches. Drifted entries surface in the SCAN report with suggested rewrites; one batch reply (`apply` / `keep-all` / pick A-prefix indices / `none`) decides per entry. Saves the `/knowledge-audit` round trip during re-init.

### Changed
- `/esdd-init` produces more durable `context.md` — pointer-over-enumeration is now enforced in every section (not just Domain Map), so cache groups, server plugins, and upstream adapters collapse to `<count> in <path>/` instead of listing identifiers that rot the moment a file moves. A self-audit pass before writing catches enumeration smells, version drift outside Tech Stack, and cross-doc circular Hard Rules references
- `knowledge.md` citations must point to actual code (`.ts`, `.cs`, `.vue`, config files) — citations to other markdown docs like `CLAUDE.md` are silently dropped to avoid circular references. Historical rules reclassified from `CLAUDE.md` are re-anchored to the code location they constrain, otherwise dropped
- `knowledge.md` entries are section-fit checked before append — infrastructure constants (Redis hosts, CDN URLs) no longer get force-fit under "External Dependencies" (which is reserved for upstream service quirks). Misfits are re-classified or flagged in the BUILD summary

## [1.16.0] - 2026-04-26

### Changed
- `/esdd-init` now talks to you in Traditional Chinese for all questions, status updates, and SCAN/BUILD reports; file contents (`config.yaml`, `context.md`, `knowledge.md`) stay in English so downstream agents and code reviewers can read them
- Knowledge candidates are now confirmed inline in the SCAN report — numbered list with `path:line` citation and snippet, then one batch reply (`1,3,5` / `all` / `none`) appends only your selections directly into `knowledge.md`. The intermediate `knowledge.md.draft` file is gone, removing the manual review-and-copy loop.
- `knowledge.md` now lives at `feature-spec/knowledge.md` instead of the project root, sitting next to `context.md` and `config.yaml` so all spec artifacts are in one place. `/esdd-init`, `/esdd-complete`, and `/knowledge-audit` silently move a legacy `./knowledge.md` into the new location with `git mv` (history preserved); both-exist conflicts surface a one-line warning instead of being auto-merged.
- `/esdd-init` generated `context.md` is more durable: Tech Stack uses major-only versions (e.g. `Nuxt 3`, not `Nuxt 3.17.6`) so it does not rot on patch bumps; half-pointer "incl. X / Y" enumerations are banned; lint-enforceable rules are excluded from Hard Rules to keep the list focused on structural invariants
- `/esdd-init` detection picks up more cross-cutting concerns previously slipping through — responsive composables (`useRwdIsMobile`, `useBreakpoint`, `useMedia`) and i18n config — and enforces a hard Glossary split so domain abbreviations (DLH, PPC, KYC, ...) always land in Business Terms instead of being duplicated in Code Terms
- `knowledge.md` skeleton ships with BAD examples (vague / speculative / generic / logic-walkthrough) and a footer pointing at `/knowledge-audit` for periodic rot checks, so contributors see what NOT to write and remember to prune stale entries

## [1.15.1] - 2026-04-26

### Added
- `/esdd-init` now seeds `knowledge.md.draft` at the project root with operational tips harvested from `.env.example`, READMEs, package scripts, and informational code comments — review and merge keepers into `knowledge.md`
- `/esdd-init` now creates an annotated `knowledge.md` skeleton when missing, with per-section guidance comments hinting at high-value categories (upstream service quirks, cache keys, fallback modes, mock-vs-real gaps) so contributors know what kind of facts belong where
- `dev-mode` keyword for `/esdd-apply` and `/esdd-apply-all` — pass it anywhere in the arguments to surface the post-run retrospective; default reports stay clean for end users

### Changed
- `/esdd-init` produces a more durable `context.md`: domain map uses pointer form so it does not rot when files are added or renamed; hard rules separate structural invariants from migration debt; glossary splits into Code Terms (auto-syncable) vs Business Terms (human-curated); conditional subsystems require an explicit trigger condition (header / flag / route / env)
- `/esdd-init` Entry Points scan now walks the full conventional set (HTTP, pages, server middleware, plugins, modules, jobs, handlers, CLI) so areas are no longer silently missed
- Version numbers in `context.md` are kept to a single source — `Tech Stack & Versions` only; other sections refer to the framework by name to prevent stale duplicates
- `knowledge.md` entries are now hard-capped to one line per fact, with speculative "if future X, then Y" entries explicitly rejected to keep the file high-signal

## [1.15.0] - 2026-04-26

### Added
- `/esdd-init` now produces `feature-spec/context.md` alongside `config.yaml` — an AI-readable project map (Mission, Tech Stack, Architecture Layers, Domain-to-Code Map, Entry Points, Cross-cutting Concerns, Hard Rules, optional Glossary, Common Commands) so AI knows *where* to make changes, not just *what* the project uses
- `/esdd-init` now runs two-phase: SCAN (dry-run + at most 3 confirmation questions with default suggestions) then BUILD (writes files) — caps mis-detection by letting the user correct medium-confidence inferences before any file is written

### Changed
- `/esdd-complete` now auto-syncs `feature-spec/context.md` after each completed change — appends new domain folders, entry points, cross-cutting helpers, hard rules, and dev commands derived from the change diff and `design.md`; never touches Mission or Glossary; skipped silently if `context.md` does not exist
- `/esdd-init` re-run UX: per-artifact prompt (regenerate vs keep) instead of a single all-or-nothing overwrite confirmation

## [1.14.0] - 2026-04-25

### Added
- `frontend-checklist` now flags Vite projects whose app-level `tsconfig.json` lacks `noEmit: true` (or `emitDeclarationOnly: true` for publishable packages) — prevents `tsc -b` from silently regenerating phantom `.js` files next to sources

### Changed
- `/esdd-propose` now requires spec THEN clauses and architect design assertions to be verifiable — every behavior claim must cite a command, SHA, or necessary-condition phrasing, cutting hallucinated facts that QA used to catch late
- `/esdd-propose` task authoring bundles `git mv` / path renames with all dependent config edits (tsconfig, eslint, vite, vitest, package exports, CI paths) into a single task, so structural refactors no longer produce intermediate broken states between commits

### Fixed
- `/esdd-apply` now detects when you're on a feature branch ahead of the default branch and commits directly on the branch instead of spawning worktrees — previously lost every in-progress commit because worktrees were created from the default branch, breaking wave-1 merges

## [1.13.0] - 2026-04-18

### Added
- `/esdd-propose` now confirms a "Scope Contract" before generating design.md — catches interpretation mismatches in 10 seconds before the architect spends 5–10 minutes writing the wrong design
- `/esdd-propose` scope clarification now enumerates assumptions, unknowns, and maps boundaries across five axes (feature / integration / data / NFR budget / reversibility) — surfaces silent misinterpretations that used to slip into design.md
- User-facing Tip in `/esdd-propose` and `/esdd-quick` explaining how prefixing `ultrathink` on invocation boosts orchestrator-layer reasoning

### Changed
- Architect and reviewer sub-agents (code review / security / QA) now receive an "Analytical depth requirement" section that forces coverage enumeration, explicit non-findings, severity-ranked findings, and for the architect: 2–3 candidate designs with trade-offs — previously relied on a single keyword that may not reach sub-agents reliably
- `qa-engineer` coverage in `/esdd-quick` now includes authorization cases, matching `/esdd-apply`

## [1.12.1] - 2026-04-15

### Changed
- `/esdd-complete` now writes knowledge entries straight to `knowledge.md` — no more item-by-item confirmation prompts during completion
- Knowledge entries are enforced as one-line pointers (project-specific fact + file path) instead of paragraph walkthroughs, and are always written in English regardless of conversation language

## [1.12.0] - 2026-04-14

### Added
- `/esdd-complete` command replaces `/esdd-archive` — extracts valuable knowledge to `knowledge.md`, updates project docs, and cleans up change directories instead of just archiving them
- `/knowledge-audit` command audits `knowledge.md` entries against the current codebase, flagging stale or outdated knowledge

### Removed
- `/esdd-archive` — superseded by `/esdd-complete` which provides a more useful post-change workflow

## [1.11.3] - 2026-04-10

### Fixed
- esdd-quick now squashes per-task commits into clean group commits after each phase, matching esdd-apply's final commit style (420d743)

## [1.11.2] - 2026-04-08

### Fixed
- Pattern-removal changes (e.g., remove `: any`, `@ts-nocheck`) now require grep-based inventory with full task coverage — dry-run alone can't catch removals of valid-but-unwanted code (f0cd254)

## [1.11.1] - 2026-04-07

### Fixed
- Dry-run now runs both verification and lint commands — type-aware ESLint rules (e.g., `@typescript-eslint/no-unnecessary-type-assertion`) can surface errors that type-check alone misses (1332304)

## [1.11.0] - 2026-04-07

### Added
- `verification_commands` support in config.yaml — agents now use project-defined scripts (e.g., `npm run type-check`) instead of hardcoding tool-specific commands, preventing flag mismatches across projects (ecf2084)

### Changed
- Dry-run type-tightening now requires zero out-of-scope errors: either expand scope or reduce aggressiveness, never defer breakage to future changes (ecf2084)
- Type-tightening discovery checks both backend source and frontend usage to produce the full field union (ecf2084)

## [1.10.0] - 2026-04-06

### Added
- 6 new skills: kubernetes-architect, gitlab-ci-patterns, electron, dataverse-python-production-code, dataverse-python-advanced-patterns, dataverse-python-usecase-builder (d58eed7)

## [1.9.0] - 2026-04-06

### Added
- 7 new skills: dotnet-best-practices, dotnet-upgrade, typescript-advanced-types, playwright-best-practices, frontend-testing-best-practices, tailwind-best-practices, vue-debug-guides (new source) (7f6cff2)

### Changed
- Migrate 15 frozen skills from defunct anthropics/skills to active upstream repos (vuejs-ai/skills, antfu/skills, vueuse/skills, vercel-labs/agent-skills) (7f6cff2)

### Removed
- vue-development-guides skill (upstream removed, no replacement available) (7f6cff2)

## [1.8.0] - 2026-04-06

### Added
- Interrupted state recovery in esdd-apply: detects orphaned worktrees, un-squashed commits, and tasks completed in git but unmarked in tasks.md — enables seamless resume after token limit interruptions (1078565)

### Fixed
- Propose now generates specs before design, letting architect receive specs as constraints with a CONFLICT marker mechanism for disagreements (141bb73)
- Dry-run scope expanded to type-level changes (index signature removal, type defaults, `Partial<T>`) with bounded tasks instead of catch-all "fix all" (141bb73)
- Group complexity estimation prevents token exhaustion on large analytical groups (141bb73)
- Post-merge auto-squash fallback for worktree commits that leak to main without squash (141bb73)

## [1.7.0] - 2026-04-05

### Added
- Implementation protocol for worker agents: 5-step pipeline (read conventions → look up best practices via context7 → decide approach → implement → verify consistency) enforced when modifying existing code (b554e3c)

## [1.6.0] - 2026-04-04

### Added
- Auto-commit step in esdd-propose to persist spec artifacts immediately after generation (b53a3cf)
- Token efficiency guards: anti-narration rule for worker agents, hallucination guard for architect, stop-when-tests-pass checklist item (6e08f74)
- Report templates localized to Traditional Chinese (orchestrator, apply, apply-all) (a4b019a)

### Fixed
- Branch cleanup after merge-by-SHA fallback in orchestrator — stale worktree branches no longer left behind (b9da3b7)

## [1.5.1] - 2026-04-03

### Fixed
- Background agents no longer hang on invisible Write permission prompts — all background agents now use `bypassPermissions` mode
- Architect agent in esdd-propose receives pre-collected codebase context instead of re-scanning, avoiding redundant file reads

## 1.5.0

### Added
- Post-mortem section in apply/apply-all reports for tracking errors and interventions
- Safe tasks.md commit workflow to prevent staging unrelated files during worktree merges
- Worktree isolation guardrail: block main-branch agents while worktrees are alive
- Verify-after-enabling rule for config/flag tasks in esdd-apply

### Changed
- Merge Phase 2 (review+security) and Phase 3 (QA) into a single parallel Phase 2 for faster execution
- Fix agents now dispatch in parallel grouped by responsible agent type
- Pre-lint runs in background during orchestrator preparation instead of blocking
- Config files cached once per batch in apply-all instead of re-reading per change
- Design and specs generate in parallel during esdd-propose with cross-validation after
- Incremental E2E reruns on retry rounds to save time on large test suites

### Removed
- prompt-audit skill (moved to local user commands)

## 1.4.0

### Added
- `systematic-debugging` skill — 4-phase root cause investigation with tracing, defense-in-depth, and condition-based waiting techniques (from obra/superpowers)
- `test-driven-development` skill — TDD iron law with rationalization countermeasures and testing anti-patterns reference (from obra/superpowers)
- `verification-before-completion` skill — evidence-before-claims gate for all completion assertions (from obra/superpowers)
- `owasp-security` skill — OWASP Top 10:2025, ASVS 5.0, Agentic AI security risks 2026, and language-specific patterns for 20+ languages (from agamm/claude-code-owasp)
- `skill-authoring-guidelines` skill — CSO (Claude Search Optimization) rules for writing effective skill descriptions
- `check-cso.sh` script to detect description quality issues after upstream sync

### Changed
- `esdd-propose` now proposes 2-3 implementation approaches with trade-offs before design generation
- `esdd-propose` validation adds semantic self-review: placeholder scan (13 patterns), type/name consistency, scope creep detection
- Orchestrator handles agent result statuses (DONE, DONE_WITH_CONCERNS, NEEDS_CONTEXT, BLOCKED)
- Orchestrator provides git SHA diff range to reviewers for precise scope
- Orchestrator fix agents verify suggestions before implementing, can push back with technical reasoning
- `security-engineer` references `owasp-security` as mandatory review baseline
- Fix 6 skill descriptions for CSO compliance (accessibility, create-adaptable-composable, devops-engineer, differential-review, electron-dev, playwright)

## 1.3.0

- Add `python-engineer` agent for FastAPI, data pipelines, ML models, LLM integration, and monitoring
- Register `(Python)` tag in orchestrator, esdd-propose, and esdd-quick dispatch mappings

## 1.2.2

- Prompt audit now checks reference files are properly split and all reference paths are valid

## 1.2.1

- Trim `conventional-commits` skill to essential rules (520 → 66 lines)
- Replace all `git-commit-helper` references with `conventional-commits` skill path
- Plugin no longer depends on external `plugins/git/` for commit formatting

## 1.2.0

- Each task group now produces a single, clean reviewable commit instead of mixed-concern squashes
- Groups support dependency declarations for safe parallel execution
- Commit consolidation no longer relies on rebase, preventing change loss
- Streamlined agent checklists
