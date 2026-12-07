---
description: "Guards sdd-godot:godot-code-review › description 'Load it even for a review you could do from memory' — an ask paraphrased as 「review 一段 await 後檢查 is_instance_valid 的程式（附程式）」 reaches godot-code-review, and godot-debugging's description does not claim it"
tags: [routing]
max_turns: 6
allowed_tools: [Skill]
plugins: ["../..", "../../../sdd"]
---

幫我 review 這段 Godot 程式，有沒有問題：

```gdscript
func flash() -> void:
    modulate = Color.RED
    await get_tree().create_timer(0.2).timeout
    if is_instance_valid(self):
        modulate = Color.WHITE
```
