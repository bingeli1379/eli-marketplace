---
description: "Guards sdd-godot:godot-export-pipeline › description — an ask paraphrased as 「升級後 export_presets.cfg 的 runnable 不見了」 reaches godot-export-pipeline, and godot-project-setup's description does not claim it"
tags: [routing]
max_turns: 6
allowed_tools: [Skill]
plugins: ["../..", "../../../sdd"]
---

升級 Godot 之後，export_presets.cfg 每個 preset 底下的 runnable 欄位不見了，CI 腳本靠它找要匯出的預設 preset，現在要怎麼改？
