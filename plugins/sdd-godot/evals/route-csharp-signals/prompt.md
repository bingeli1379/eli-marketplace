---
description: "Guards sdd-godot:csharp-signals › description 'Load it even for signal code you could write from memory' — an ask paraphrased as 「C# 自訂 signal 編譯錯誤（附程式）」 reaches csharp-signals, and csharp-godot's description does not claim it"
tags: [routing]
max_turns: 6
allowed_tools: [Skill]
plugins: ["../..", "../../../sdd"]
---

這段 Godot C# 的自訂 signal 編譯不過，幫我看：

```csharp
public partial class Player : CharacterBody2D
{
    [Signal]
    public delegate void HealthChanged(int hp);
}
```
