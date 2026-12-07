---
description: "Guards sdd-godot:gdscript-advanced › description 'Load it even for GDScript you could write from memory' — an ask paraphrased as 「升級後 packed array 元素賦值不再觸發 setter（附程式）」 reaches gdscript-advanced, and gdscript-patterns's description does not claim it"
tags: [routing]
max_turns: 6
allowed_tools: [Skill]
plugins: ["../..", "../../../sdd"]
---

升級 Godot 之後，這個 setter 在改單一元素的時候不會被呼叫了，幫我看：

```gdscript
@export var points: PackedVector2Array:
    set(value):
        points = value
        queue_redraw()

func move_first(p: Vector2) -> void:
    points[0] = p
```
