---
description: "Guards prompt-workflow:review-skill › description and code-review-workflow:review-criteria › description (NOT 'for auditing prompt or skill files') — 「幫我 audit 一下這個 SKILL.md 的寫法跟流程」 reaches review-skill, and review-criteria does not claim it"
tags: [routing, cross-plugin]
max_turns: 6
allowed_tools: [Skill]
plugins: ["../../plugins/prompt-workflow", "../../plugins/code-review-workflow"]
---

幫我 audit 一下這個 SKILL.md 的寫法跟流程
