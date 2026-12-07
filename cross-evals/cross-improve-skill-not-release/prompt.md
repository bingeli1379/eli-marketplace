---
description: "Guards dev-workflow:release › description (NOT 'A complaint ABOUT a skill named /release is not this skill; that is a request to improve that skill') and prompt-workflow:improve-skill › description — 「/release 那個 skill 上次產的 changelog 排版很亂，幫我改它的寫法」 reaches a prompt-workflow skill that edits skills, and release does not claim it"
tags: [routing, cross-plugin]
max_turns: 6
allowed_tools: [Skill]
plugins: ["../../plugins/dev-workflow", "../../plugins/prompt-workflow"]
---

/release 那個 skill 上次產的 changelog 排版很亂，幫我改它的寫法
