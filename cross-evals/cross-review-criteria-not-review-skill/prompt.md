---
description: "Guards code-review-workflow:review-criteria › description and prompt-workflow:review-skill › description (NOT 'application code') — 「幫我 review 這包 diff，改的是 src/Controllers/OrderController.cs 的錯誤處理」 reaches review-criteria, and review-skill does not claim it"
tags: [routing, cross-plugin]
max_turns: 6
allowed_tools: [Skill]
plugins: ["../../plugins/prompt-workflow", "../../plugins/code-review-workflow"]
---

幫我 review 這包 diff，改的是 src/Controllers/OrderController.cs 的錯誤處理
