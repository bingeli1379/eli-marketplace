---
description: "Guards sdd-godot:godot-tween-animation › description 'Load it even for tween code you could write from memory' — an ask paraphrased as 「慢動作時 UI tween 不想受 time_scale 影響」 reaches godot-tween-animation, and godot-ui's description does not claim it"
tags: [routing]
max_turns: 6
allowed_tools: [Skill]
plugins: ["../..", "../../../sdd"]
---

我用 Engine.time_scale = 0.2 做慢動作，可是 UI 的 tween 動畫也跟著變慢了，要怎麼讓 tween 不受 time_scale 影響？
