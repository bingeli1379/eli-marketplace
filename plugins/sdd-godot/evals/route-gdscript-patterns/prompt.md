---
description: "Guards sdd-godot:gdscript-patterns › description 'Load it even for GDScript you could write from memory' — an ask paraphrased as 「升級後 override 少了 return 報錯（附程式）」 reaches gdscript-patterns, and gdscript-advanced's description does not claim it"
tags: [routing]
max_turns: 6
allowed_tools: [Skill]
plugins: ["../..", "../../../sdd"]
---

升級 Godot 之後這段 GDScript 開始報錯，幫我看怎麼改：

```gdscript
class_name Weapon extends Node
func get_damage() -> int:
    return 10

class_name Sword extends Weapon
func get_damage():
    print("sword swing")
```
