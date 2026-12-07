---
name: skill-authoring
description: "Use BEFORE writing or editing any skill or agent prompt file — a SKILL.md, an agent .md, an output style, a bundled references/ or templates/ file — or a plugin's hooks.json, hook script or mod, or any part of one: a description, a step, a guardrail, a flag. Covers trivial-looking edits, authoring done inside a larger task, and changing how a skill FIRES rather than what it says — its trigger wording, its invocation flags, when it loads, who may call it. Triggers on create, add, write, edit, refine, restructure, shorten, optimize a skill or agent, and their everyday forms in ANY language: \"make a skill for this\", \"tweak that skill\", \"add a rule to it\", \"make it command-only\", \"stop it auto-triggering\", \"why doesn't it trigger\", \"write a mod\", \"hook or mod?\", \"port hooks to a mod\", 「改一下這個 skill」、「加一條規則進去」、「這個 description 太長」、「改成只能 command 觸發」、「不要自動跳出來」、「調一下觸發條件」、「做一個 mod」、「該用 hook 還是 mod」、「hooks 改成 mods」。Write-time side only — judging an existing file against criteria is the audit pass."
user-invocable: false
---

# Writing a skill

**Read `${CLAUDE_PLUGIN_ROOT}/references/authoring-rules.md` now, before you touch the file — with the Read tool and `allow_large`, never `cat` or a shell pipe.** It is about 55KB on very long lines, so a shell read is truncated to a preview and the rules that bite hardest are in the half you then never see. Observed 2026-11-05: it was `cat`-ed, came back as a 2KB preview, and had to be re-read properly. It is the catalogue of every rule about what a good skill or agent file looks like — trigger wording, examples, structure, naming, step handoffs, state changes, which mechanism a plugin's hooks and mods should use, what a bundled script's interface carries, what a plugin's eval cases must hold, outside dependencies, safe editing, where content lives, and the order to cut cost in. Each entry states the rule, what breaks without it, and how the violation is visible. Follow it while writing; do not work from a memory of it.

The same catalogue is what `/review-skill` audits against, so the rules you write to are the rules you get checked against.

**A new rule goes in the catalogue, not in this file** — that keeps one home for it and gets it enforced on both sides at once. A rule about how to *converse* with the user belongs in neither: that is session conduct, and it lives in a `CLAUDE.md` or an output style.

## Before you call it done

1. Run the repo's own structure/lint script if it ships one — it catches name/directory mismatches, dangling reference paths, and glued step citations for free.
2. Run `/review-skill` on what you changed. It applies the audit form of the same catalogue; anything it finds was a rule that needed sharpening, so fix the file *and* consider whether the catalogue entry should have said it.
   **If it is not available**, do the two checks that catch the most on their own: re-read the full file top to bottom (not the diff), and for anything you inserted, ask the four insert questions from the catalogue's *Editing an existing skill* section.
