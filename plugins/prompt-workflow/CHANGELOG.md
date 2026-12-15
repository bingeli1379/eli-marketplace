# Changelog

## [0.2.41] - 2026-12-15

### Changed
- Agent roles that differ only in the skills they load are no longer flagged when written. They stand while those skills still change their output, and `trim-skills` flags them once the current model no longer needs them.

## [0.2.40] - 2026-12-15

### Added
- Flag agent files that are separate roles only because they load different skills, instructions or examples. A role now needs its own enforced tool set or its own acceptance criteria to stand apart, and `trim-skills` reports splits that fail this test.

## [0.2.39] - 2026-12-14

### Added
- Warn dual-client plugins that a hooks path in the Codex manifest replaces the default `hooks/hooks.json`, while Claude Code adds to it, so a Claude-only hooks file stays out of Codex.

## [0.2.38] - 2026-12-14

### Added
- Run `usage-audit` in Codex to see explicit skill invocations, observed skill file reads and completed MCP calls as separate counts.
- Use `improve-skill` and `trim-skills` with Codex installation and session evidence while keeping edits in the local source checkout.
- Check Codex discovery, invocation and execution when writing or reviewing skills that support both clients. The shared rules cover resources, subagents, hooks and installation checks.

### Fixed
- Keep `usage-audit` available for explicit selection in Codex and out of automatic selection.

## [0.2.37] - 2026-12-12

### Added
- Use `/improve-skill` to reproduce a reported problem and rerun the same check after the fix. See what changed and which fixes still need verification.
- Compare eval scores before and after `/trim-skills` using the current session’s engine. See each score drop and why any comparison was skipped.

### Fixed
- Keep files with incomplete usage evidence off the deletion list. Zero matches in Claude history alone cannot rule out Codex usage.
- Recheck the commit and working tree before applying approved trims. Repeat the audit and approval if either changed.
- Run local checks in Codex and flag any skipped Claude-only validation.

## [0.2.36] - 2026-12-09

### Added
- Slimming your skills now also looks for harness structure that a stronger model no longer needs: a review after every step instead of one on the finished work, a forced hand-off to a sub-agent, fixed roles split by stack, and token or time limits that are too small or hidden from the run.

## [0.2.35] - 2026-12-07

### Added
- Writing or reviewing a skill now says which skills owe eval cases: every skill a request is meant to reach, every NOT clause, and every phrasing two siblings both claim, but not command-only skills, skills only agents reach, or reference skills nobody contests.
- A boundary between two plugins that do not depend on each other is now tested by a case that loads both, so a description that steals a phrasing from another plugin's skill is caught. This includes a NOT clause that describes the other skill without naming it.

### Changed
- After a description edit, the check now reruns every routing case that shares the skill listing (the plugin's own, its dependents', and the cross-plugin ones), not only the cases guarding that skill.
- Changing a rule now means reading the eval cases that guard it first, and rewriting or retiring them with the rule instead of leaving them to fail.

## [0.2.34] - 2026-12-07

### Fixed
- Writing or reviewing eval cases for a plugin that depends on another plugin now requires each case to load that dependency and the suite to run from the repo root. Without it the plugin under test never loads, so its routing cases fail and its "should not trigger" cases pass without testing anything.

## [0.2.33] - 2026-12-07

### Added
- Writing or reviewing a skill now covers its eval cases too. Each case says which rule of the skill it guards, a case kept in the repo only uses read-only tools and has no effect outside its run, and a fix counts as verified only when its case passes across several runs. `/review-skill` checks eval case files against these rules.

### Fixed
- `/trim-skills` leaves your eval cases untouched while it trims, so the before-and-after comparison still runs when a removed rule had a case guarding it. That case's lower score is reported as expected, and the case is listed for you to delete once the trim is committed.

## [0.2.32] - 2026-12-07

### Added
- `/trim-skills` now checks its own work against your eval suite. When a plugin it trimmed has one, it runs the suite on the version before the trim and on the trimmed one, and lists every case whose score dropped, so you can see whether a rule a stronger model "no longer needs" was really safe to remove before you commit.

## [0.2.31] - 2026-12-03

### Fixed
- `/review-skill` reviews the whole set in one run, however many files it has, and gives one report at the end instead of stopping after the first batch and handing the rest back. Progress is written to a file as it goes, so a long run does not lose findings, and only a run you actually stop lists the files it never reached.

## [0.2.30] - 2026-11-18

### Changed
- Writing or reviewing a skill that takes in outside material and checks it against what it already holds (a new principle, a source to learn from, another team's practice) now requires comparing the matched entry in full. "Already there" counts only for what the existing entry actually says, and anything the new material adds or contradicts is handled instead of being skipped as a duplicate. `/review-skill` flags a step that stops at "skip if it already exists".

## [0.2.29] - 2026-11-15

### Fixed
- `/usage-audit` no longer recommends removing a plugin whose MCP server is still in use just because a personal copy shadows one of its skills, and it names the shadowed skills wherever they appear.
- `/improve-skill` stops after three rounds of validating and fixing and reports what still fails, instead of looping.
- `/trim-skills` names its run directory in local time (GMT+8).

## [0.2.28] - 2026-11-12

### Fixed
- Asking what could be improved now reaches `/improve-skill` whichever word you use for it. It listed 改進 but not 優化, so an ask phrased as 「有什麼可以優化的」 went unanswered until the command was typed by name. The wording now covers both, and it says plainly what it is not, so an audit against criteria or a prune of what a stronger model no longer needs stop matching it by accident.

## [0.2.27] - 2026-11-05

### Fixed
- Writing, reviewing or improving a skill now reads the full authoring rulebook instead of the first page of it. All three commands pointed at the same rules file without saying how to open it, and read through the shell it comes back cut off after a couple of kilobytes, so most of the rules an edit is judged against were never in view. Each pointer now names the way to read it whole.

## [0.2.26] - 2026-10-28

### Changed
- A `/trim-skills` sweep now hands each slice's audit and edit report over as a file instead of returning it inside the reply, and the fresh-eyes review afterwards does the same. Those reports are several tables each, and arriving all at once they were being cut off part-way through — a half-delivered candidate table looked exactly like a slice with less to remove. The reply now carries the counts and the path, and a slice whose report never arrives is marked as such instead of counting as audited.

### Fixed
- The sweep's report directory is now named in the report you approve. Approving a sweep can happen in a later sitting, and until now the directory was only held in the running session, so coming back to it left the audits unreachable.
- The hand-off at the end now names any slice whose report never arrived, saying whether that leaves its changes unverified or unreviewed. It previously read as a complete sweep either way.


## [0.2.25] - 2026-10-27

### Fixed
- `/improve-skill` no longer bumps the version or writes the changelog entry itself; its handoff names the release skill for that instead. Both of them claimed the work, so whichever you ran first decided the outcome — run the improvement first and the release afterwards found nothing left to do, which quietly skipped its own checks too: picking the right baseline, keeping sibling manifests on the same version, and sweeping for other packages with unreleased work. Where no release skill is installed it still bumps the version and writes the entry, and says in the handoff that it did.

## [0.2.24] - 2026-10-24

### Added
- The writing and audit rules now cover a script a skill ships and runs. It keeps only what cannot be asked for in a sentence — the work that must come out the same every time, the guards on your own files, and the switch that turns on the destructive action — so flags that merely preview, redirect or pick a subset no longer get written.
- A script that writes, overwrites or deletes now does nothing but report on a plain run; it only applies when the step that owns the action passes the switch. Checking what it would do is simply running it with no argument.
- `/review-skill` now reads a bundled script's arguments and how the skill calls it, and reports what it finds alongside the other findings.

### Changed
- The warning about a mod depending on an event the built-in guard swallows no longer stops at `classic.*` events. The guard covers a much wider set that moves with each release, so the rule now tells you to read the list it prints as it loads and confirm the one event your mod needs in a real run.

## [0.2.23] - 2026-10-24

### Added
- The writing and audit rules now cover a file that several runs or skills share. It must say who writes it, where the next run resumes, what a missing file means, and ask before overwriting anything you confirmed. Parallel writers take a lock.
- A cache is now checked again each time it is read, and its key must name everything that can change the answer, so an entry saved early in the day is not served stale in the evening.
- The rules now say where a plugin keeps its data: caches in the plugin's data folder that survives updates, anything you own in a folder outside the plugin, and nothing under the plugin's install folder.
- A subagent's long result now goes into a file the dispatch names, with only the verdict and the path in the reply. A missing file counts as a missing result and is never filled in by guessing.

### Changed
- A skill that another skill, an agent or an output style loads can no longer be command-only, because that flag blocks the load.
- A rule added to an existing reference file now has to be named by a step that loads the file, and a pointer to a file too large to read whole says how to open it.

## [0.2.22] - 2026-10-21

### Added
- `/improve-skill` now also reviews a skill that should have loaded and did not. When you did a skill's job by hand, or asked for it in your own words, and the skill stayed unloaded, it fixes the skill's description so that phrasing reaches it next time, in the language you typed.
- `/improve-skill` counts a fact you had to supply by hand, when a tool in the session could have fetched it, as a problem with the skill that owns that workflow.

### Changed
- When a problem is something a script can detect, such as a name that does not match its folder, a path that points at nothing, or a value over a limit, `/improve-skill` now extends the repo's structure script instead of adding a rule to the text. It checks that the new check fails on a copy that has the problem.

## [0.2.21] - 2026-10-11

### Added
- `/trim-skills` now also finds files nothing uses any more — scripts, references, templates and config left behind by earlier edits. Before calling a file unused it checks the ways a plain search misses: loaded by module name, picked up through a folder scan or a built-up path, or only ever run by hand. Files it cannot rule out come back as your call, with the evidence, instead of as deletion candidates.
- `/trim-skills` also flags where a skill's text and its script disagree, such as a cache the text promises and the script never reads. Bugs and code quality inside a script are left to a code review.

## [0.2.20] - 2026-10-09

### Added
- `/trim-skills` finds what a stronger model no longer needs in prompt files you author — one skill, one plugin, or the whole repo. It audits in parallel and stops at a report you approve before anything changes, then reviews every edited file with fresh eyes, because trimming is what tends to break things. Run it after a model upgrade, or whenever your skills feel heavy.

## [0.2.19] - 2026-10-09

### Changed
- `/review-skill` and the authoring rules no longer protect a one-line rule just because it is short. A rule that only restates what the model already does, with no recorded failure behind it, can now be removed like any longer passage, so trimming a prompt for a stronger model is no longer blocked by the rulebook itself.
- A skill's guardrails now hold only rules that live nowhere else, or a one-line pointer to the step that owns the rule. Short restatements of a step are gone, because the restated copy is the one that goes stale and is read last.
- `/review-skill` and `/improve-skill` drop guardrails that repeated their own steps; every rule they carried is still in the step that owns it.

## [0.2.18] - 2026-10-07

### Fixed
- `/improve-skill` no longer stops at its own review's report: it fixes the items the review left under 待修 and ends on its usual handoff, instead of showing the review as its final answer.

## [0.2.17] - 2026-10-06

### Fixed
- `/review-skill --report-only` now lists the findings it left unfixed under 待修 and states its judgement calls as recommendations, instead of a report shaped as if everything had been fixed. `/improve-skill` takes that list as its work items.

## [0.2.16] - 2026-10-04

### Added
- Writing or porting a plugin's hooks to a mod now brings in the rules a real port tripped over: data several sessions share belongs in the plugin store, a user-installed mod cannot rely on `classic.*` events where the built-in guard loads, parallel tool calls all finish together, and a mod's tests prove only what they can capture, with the rest checked in a headless run.

### Changed
- `/improve-skill` also type-checks a changed mod with `tsc`, which catches a wrong result shape that `claude plugin validate` and `claude plugin test` both pass.

## [0.2.15] - 2026-10-04

### Added
- Writing a plugin hook or a mod now loads the authoring rules too, and they cover which to build: a permission rule, a settings hook, or a mod. They also flag the mod pitfalls that cost the most: a guard that a mod can quietly override, per-turn text that breaks the prompt cache, a mod duplicating a hook another harness still needs, and a drawing with no fallback where nothing draws.
- `/review-skill` now reads a plugin's hook scripts and mod code against those rules, and `/improve-skill` validates a changed mod with `claude plugin validate` and `claude plugin test`.

## [0.2.14] - 2026-09-24

### Added
- Run `/improve-skill` with nothing after it, or just ask it to look for what could be improved, and it now reviews every skill, agent, output style and hook from your own plugins that the session used, instead of needing you to name one. Built-in and third-party ones are skipped and listed rather than stopping to ask where their source lives.

### Changed
- `/improve-skill` no longer stops at the first problem it finds. It walks through every time each target was used, and the report ends with a verdict for each one, including the ones that came out clean.

## [0.2.13] - 2026-09-14

### Changed
- `/review-skill` can remove a rule now. It used to need proof that the model never makes a given mistake, which nothing can supply, so an audit could only ever add. A rule is kept when something is recorded behind it — a measured failure, a project convention, a harness fact — and may go when it scripts a route the model can find itself, restates a model default with nothing recorded against it, or duplicates a rule that already has a home. Every removal is named in the report with the reason that applied.
- Emphasis is now separable from the rule it sits on. Dropping caps, a third restatement or a "this is NOT optional" counts as trimming; turning a `must` into a `consider` is still reported as softening and put back.
- The rules and criteria themselves lost their arguments and anecdotes. Every harness fact, report contract and deterministic check is unchanged.

## [0.2.12] - 2026-09-09

### Added
- When you audit a skill, the review now also reads the sibling reference files that split the work with whatever you changed — the one that states a budget the other spends, or that declares which of the two owns a case. Stopping at the changed file's owner missed exactly those, because the two halves of a split share no wording for the duplication sweep to find, so each half read as correct on its own and the contradiction only surfaced the next time someone followed the stale one. A sibling picked up this way is compared against your change and nothing more, and the report says which files were read at that reduced depth.

### Fixed
- `/improve-skill` now finds a repo's own authoring conventions when its maintenance skills are committed under the plugin they serve. It only looked in the live `.claude/skills/`, which is routinely git-ignored and holds symlinks into that committed source, so an empty directory was read as "this repo states no conventions" and the edit fell back to generic instinct.

## [0.2.11] - 2026-08-31

### Added
- The audit now catches a prompt file growing one example at a time. Every block an edit adds has to be a rule covering a class of cases, a genuine exception, or evidence for a rule already there — an added block that is just one more instance of an existing rule means widening that rule instead. Nothing caught this before: the two rules meant to prevent it govern what the author did, which no audit can see from the file. Measured over three large prompt files, 30 successive revisions shrank twice.

## [0.2.10] - 2026-08-29

### Fixed
- The last release told you the "could say this in fewer words" band was 4-5% of a file's prose. That number was a hand pass counting its own over-trimming as a saving. Measured properly on two unrelated prompt files, it is 0.13% and 0.02% — so if the audit reports almost nothing here, that is the honest answer, not a miss.
- Filler adverbs ("actually", "genuinely", "simply") no longer count as trimmable. In a prompt file they are almost always doing real work — "only when a simpler option genuinely fails" means something different without it — so the audit no longer suggests removing them, and no longer widens your rules by doing so.

## [0.2.9] - 2026-08-29

### Added
- The audit now points out sentences that could say the same thing in fewer words: a subject the entry before it already established, a filler adverb, a clause spliced onto the previous sentence. On one always-loaded file that band was roughly 4-5% of its English prose, paid on every turn it loads. It only ever reports these — rewriting a whole file's prose in one pass is your call, not something an audit does on its own.
- It also catches the opposite, which nothing caught before: a trim that already happened and quietly widened a rule. Drop "closing the line" from "a bare verb stub closing the line" and the sentence reads tighter while matching cases it never did. Nothing was deleted and the surrounding words are unchanged, so the removed-rule and item-count checks both waved it through. That one gets fixed during the pass.

## [0.2.8] - 2026-08-29

### Added
- Merging two overlapping rules now has to account for what the merged wording dropped. Deciding they overlap used to be the whole test; now each clause of the old text has to be findable in the new one, and a clause with nowhere to land either goes back or gets said out loud. The audit also names the one case that check cannot see: an inverted lead, where every clause survives but the main sentence flips, so "this is fine, just not the default" quietly becomes "this is the usual mistake" and steers you into over-correcting.

## [0.2.7] - 2026-08-28

### Added
- Writing a skill now has a stated shape: `SKILL.md` holds the procedure, and the body of knowledge each step applies gets a name of its own. That unit never refers back to the step that called it, so you can replace it without rereading the whole flow.
- Pulling material into its own file gains a fifth accepted reason, a second owner or a variant that genuinely exists. An imagined one still does not count, so the rules will not talk you into abstractions nothing needs yet.
- The borderline between keeping something inline and splitting it out is now settled by the shape of the content. An enumeration the world keeps adding to moves out while it is small; a closed thing like a two-rule precedence or a fixed field set stays put however often you edit it.
- A rule is stated as what is true rather than narrated. The audit now catches a rule written as an entry in the file's own diary ("also remember to check Y") or as a first-person plan ("I should read X first"), and rewrites it instead of leaving you to spot the voice yourself.

### Changed
- The audit gains criterion `y`. Knowledge dissolved into step prose with no name is fixed during the pass, while a named block that could move to its own file is reported for you to decide, since creating a file is a restructure only you can approve.

## [0.2.6] - 2026-08-24

### Added
- A skill description that has grown past its budget is now shortened during the audit instead of only being pointed out. Its budget and the way to meet it are both written down already, so there was nothing left for you to weigh.

### Fixed
- Shortening a description can no longer quietly cost it the wordings that reach the skill. The audit now checks the situations that should match against both the old and new text, reports the list it checked, and puts back anything that stopped matching.

## [0.2.5] - 2026-08-23

### Added
- The authoring rules gain a fourth reason to pull material into a `references/` file: **when its effect depends on arriving late in the run.** Every run needs it, but read at load it is buried under everything read since — so the extraction buys position, not laziness. A rule that has to win against the model's default at the moment the output gets written is the shape. It carries a cost the other three do not, and the rules now say so: the pointer has to be obeyed, so it belongs in the step that uses the material, written as an action rather than a note.
- `/review-skill` gains two defect classes and a stronger closing sweep, aimed at the same problem: a run that finds one more thing every time you re-run it. **Class 13** catches an output slot whose legal values are defined nowhere — the report reads fine on its own and only fails when you put two runs side by side. **Class 14** catches a precedence order that resolves to an assignment the winning target cannot carry, which is invisible to every check that looks at one rule at a time. And step 7's blast-radius sweep now re-runs both against the text the fixes just wrote, because a fix is exactly what creates them — that is the defect shape that used to survive until the next round.

### Changed
- Two plugins you maintain can now lean on each other. The authoring rules used to ban every cross-plugin reference outright, so a plugin could only copy what its neighbour already owned. What actually breaks is the hard form — a file path into another plugin, or a step that cannot finish without it — while a skill loaded by name with a plan for its absence simply falls back to the plugin working alone. That lazy form is now the encouraged way to chain two of them, and a declared `dependencies` relationship still permits the hard form outright. `/review-skill` and `/improve-skill` were both rejecting the lazy form, so both move with the rule rather than after it.

## [0.2.4] - 2026-08-22

### Changed
- `/usage-audit` now opens with what your setup costs, not with how it measured. Three figures lead the report: what your skills charge every turn, how much of that never fires, and how much of *that* you would actually get back by removing something. The third one is new and it is the one that matters — the never-fired total includes silent skills sitting inside plugins you are keeping for another reason, which no uninstall reaches, so reading it as the saving overstated what a cleanup returns by more than half. The old Coverage block is gone: the session window moved under the MCP table it justifies, and anything the run could not read stays a line beside the cost figures.

### Fixed
- Every installed plugin now appears in the plugin table. It used to list only the ones that ship skills, so a plugin you reach entirely through its MCP server was missing from the inventory and got no verdict at all — on a real setup that quietly left out a server with 41 calls behind it.
- A plugin the run cannot measure is now left unjudged instead of being recommended for removal. One that ships only commands or agents, or whose install folder has gone missing, says which of the two it is. Treating "nothing recognised on disk" as "ships nothing" would have told you to remove three plugins that were working fine.
- The session window is read from the messages instead of from file timestamps. A transcript keeps being written to, so its file timestamp is when the session *ended* — the window looked like it began when the oldest session finished, hiding 24 of 55 days. A server with no calls over that window is the whole case for removing it, so a short window made that case look weaker than it was.
- The per-turn cost total no longer reads as your whole cost. The skills built into Claude Code charge their descriptions every turn as well and cannot be counted from disk, so the report now states which skills its totals cover and how many it had to leave out.

## [0.2.3] - 2026-08-22

### Changed
- `/usage-audit` now lays the report out as four tables instead of three. Every MCP server is listed and ranked by calls with the dead ones in bold, because a list of zeros cannot show a server *sliding* toward zero while it is still worth keeping. Your own `~/.claude/skills` are expanded one row per skill, since that is how you delete them; marketplace plugins stay rolled up per plugin, since that is how they arrive and leave. The plugin table now shows what a plugin weighs next to how much of that its silent skills are burning — one number without the other tells you nothing about whether to act.

### Fixed
- Skills and plugins that cost nothing are no longer billed as if they did. A command-only skill is not in the model's listing at all, and a disabled plugin loads nothing, yet both were being counted by description length — and both were topping the list of things to prune on a real run. They now read zero, and the disabled ones are named in Coverage so you can see they were excluded rather than missed.
- A server the report tells you to remove now tells you how. The removal command for each scope came back, including the one case where `claude mcp remove` cannot run at all — a project whose directory is gone — where the fix is a hand-edit of `~/.claude.json` and a backup first.
- Every plugin in the report now gets a verdict that fits it. A plugin whose every skill fires had no defined recommendation, and a row where all the silent skills were command-only could print a reason that was simply untrue.
- `/review-skill` now re-checks the commands and paths in a file that goes stale on its own. A `CLAUDE.md` naming a build command rots because the codebase moved, with nobody touching the file — so scoping that check to the diff passed a command that no longer runs.

### Added
- The authoring rules now settle what happens when another skill's guidance on writing skills is loaded on the same turn. This plugin's catalogue wins on judgment; the other source is trusted only for the harness mechanics it documents first-hand. Without that, whichever the model read last was the one that won.

## [0.2.2] - 2026-08-22

### Changed
- A slash command's argument now has a place to live that is not its description. Naming the three ways a skill can be reached told a command-only description to say what the command does and stop, which correctly pushed the argument out — and left nowhere for it to land, so trimming a description either dropped the argument or kept paying for it in the one field the person typing the command never sees. It goes in `argument-hint` now, which is what the slash-command menu actually shows you. The audit flags the two ways that field quietly does nothing: indented under another frontmatter key, or sitting on a skill you cannot type.

## [0.2.1] - 2026-08-22

### Fixed
- Editing a skill in a language other than English now pulls in the authoring rules. The write-time rules listed their everyday phrasings in English only, so a request phrased in your own language did not reach them and the edit got made without them — including the rule that "only trigger on the command" is a frontmatter flag and never something you write into the description.
- `/improve-skill` reads the authoring rules before it writes, not after. It used to reach them only through the audit it runs at the end, so its edits were measured against rules it had not yet read and the audit came back with findings against its own work.
- `/review-skill` no longer promises to finish a job it cannot. Pointed at something the size of a whole marketplace it kept going until it ran out of room and stopped partway with no record of what was left, which reads exactly like having covered everything. It now says up front how much it will not get to, works the files other files depend on first, and hands back the remaining list so a later run picks up from there.
- A server that made no calls is now sized instead of written off. The removal table used to call its context charge unmeasurable, which reads as zero; half of it is not, and that half is now counted per server — separating a real zero from a server that simply was not connected this session.

### Changed
- The authoring rules now name the three ways a skill can be reached, side by side, with what each one's description has to hold: selectable by the model, command-only, or model-only. The two failures they prevent are opposite — paying for a list of phrasings nothing can match, and trimming away the only surface that could have reached the skill at all.

## [0.2.0] - 2026-08-22

### Changed
- The plugin is renamed from `agent-ops` to `prompt-workflow`. The old install name no longer resolves, so reinstall as `prompt-workflow@eli-marketplace` to keep getting updates. The new name pairs it with `dev-workflow`: that one works on your code, this one on the prompt files that steer the model.
- `/usage-audit` only runs when you type it. A passing remark about your setup no longer reaches it, because the run reads your whole session history and starting that is your call.

### Added
- Writing, auditing, and improving prompt files now happen here. `skill-authoring` (the write-time rules), `/review-skill` (the audit), and `/improve-skill` (feed a real-usage problem back into a skill's source) moved in from `dev-workflow`, alongside the shared authoring catalogue they both read.
- The authoring rules now cover who may invoke a skill: decide it before writing the description and say it with the frontmatter flags, because a "never auto-trigger" sentence written into a description binds nothing and is charged on every request.

### Fixed
- The plugin now appears in the Codex marketplace. It had never been registered there, so Codex users could not install it at all while everything looked fine on the Claude side.

## [0.1.1] - 2026-08-21

### Added
- A project's MCP server whose folder is no longer on your machine is now called out as leftover config rather than skipped as unmeasurable — it can never load again, and the report names the `~/.claude.json` entry to delete. It says only that the folder is missing, never why: a check like this cannot tell a deleted project from one on a drive you have not plugged in.
- The list of skills that DID fire now shows what each one's description costs you per turn. A skill you called once that carries a long description is the one worth rewriting, and a table of call counts alone made it look no different from a cheap one.

### Fixed
- A project's MCP server the history never covered could be recommended for removal off the summary table alone, retiring something on evidence that was never collected. The summary now carries the same exception the detailed rules already had.
- Removing a project server whose folder is gone used to hand you a command that cannot run, because it has to change into that folder first. You now get the config entry to edit instead.
- Every zero-call server is shown with where it actually loads, which now includes "nowhere" for one whose folder is missing.

## [0.1.0] - 2026-08-21

### Added
- `/usage-audit` — tells you which of your installed MCP servers and skills have actually been used, and what to do about each: keep it, disable the server, or deal with a plugin whose skills never fire.
- Rows are ranked by what they cost you per turn, not by how many skills a plugin holds. A skill's description sits in context on every request while its body is only loaded when it fires, so a skill that never fires is a fixed charge for nothing — and thirty terse skills can cost less than six verbose ones. The report opens with that total and how much of it is going to waste.
- An unused skill is not treated like an unused server. A server nobody called is surplus. A plugin whose skills never fired is only dead weight if nothing else in it is reached either — another of its skills, or its own MCP server — and the run decides that from the data instead of asking you.
- Every server is reported with where it was declared and the command that removes it: your own config, a named project's config, or the plugin that ships it. A plugin-shipped server names both the plugin and its marketplace, because the same plugin name can exist in more than one.
- MCP results are per server, never per tool. Which tools a server offers can only be learned by connecting to it, so a tool that never fired cannot be told apart from one that does not exist — a server that never fired can be, and that is what you would switch off anyway.
- A fixed report shape — four sections, named columns, one row per item — so two runs can be put side by side.

### Notes
- Requires `python3`. Without it the run stops and says so; every verdict rests on the collection step, so there is no partial result worth showing you.
- Anything the run could not measure is named rather than counted as zero: a server whose project has no session history gets no verdict at all, and a name in your history with nothing installed behind it is left alone instead of being guessed into a rename.
