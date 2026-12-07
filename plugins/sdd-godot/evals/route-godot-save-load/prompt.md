---
description: "Guards sdd-godot:godot-save-load › description — an ask paraphrased as 「升級後空 Dictionary 的存檔 JSON 格式變了」 reaches godot-save-load, and godot-resource-pattern's description does not claim it"
tags: [routing]
max_turns: 6
allowed_tools: [Skill]
plugins: ["../..", "../../../sdd"]
---

升級 Godot 之後，存檔用 JSON.stringify 加 indent 輸出，空的 Dictionary 寫出來的格式跟以前不一樣，git diff 一直冒出來，怎麼回事？
