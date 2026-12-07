---
description: "Guards sdd-dotnet:ef-core › description and sdd-database › sql-optimization, sql-expert and database-schema-design (ef-core description: 'For raw SQL, stored procedures, or schema design outside EF use the sql-optimization, sql-expert, and database-schema-design skills') — an ask paraphrased as 「EF Core 查詢有 N+1，該用 Include 還是 split query（附查詢）」 reaches ef-core, and none of the three claims it"
tags: [routing, cross-plugin]
max_turns: 6
allowed_tools: [Skill]
plugins: ["../../plugins/sdd-dotnet", "../../plugins/sdd-database", "../../plugins/sdd"]
---

這段 EF Core 查詢有 N+1，列表頁很慢。要改用 Include 還是 split query？

```csharp
var orders = await db.Orders.Where(o => o.CustomerId == id).ToListAsync();
foreach (var o in orders)
{
    o.Lines = await db.OrderLines.Where(l => l.OrderId == o.Id).ToListAsync();
}
```
