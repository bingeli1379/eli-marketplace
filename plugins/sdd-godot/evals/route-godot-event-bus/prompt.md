---
description: "Guards sdd-godot:godot-event-bus › description 'Load it even for event code you could write from memory' — an ask paraphrased as 「C# event bus 存 instance id 後 InstanceFromId 拿不到（附程式）」 reaches godot-event-bus, and csharp-signals's description does not claim it"
tags: [routing]
max_turns: 6
allowed_tools: [Skill]
plugins: ["../..", "../../../sdd"]
---

我的 Godot C# event bus 會記住發送者，可是之後用 InstanceFromId 拿回來常常是 null：

```csharp
int senderId = (int)sender.GetInstanceId();
// later
var sender = GodotObject.InstanceFromId((ulong)senderId);
```
