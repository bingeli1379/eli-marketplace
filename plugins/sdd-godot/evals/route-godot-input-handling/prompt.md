---
description: "Guards sdd-godot:godot-input-handling › description 'Load it even for … code you could write from memory' — an ask paraphrased as 「用 device 分辨鍵盤跟手把、做本地雙人（附程式）」 reaches godot-input-handling, and godot-player-controller's description does not claim it"
tags: [routing]
max_turns: 6
allowed_tools: [Skill]
plugins: ["../..", "../../../sdd"]
---

我的 Godot 遊戲要做本地雙人，玩家一用鍵盤、玩家二用手把。現在這樣判斷，幫我改：

```gdscript
func _input(event: InputEvent) -> void:
    if event.device == 0:
        player_one.handle(event)
    else:
        player_two.handle(event)
```
