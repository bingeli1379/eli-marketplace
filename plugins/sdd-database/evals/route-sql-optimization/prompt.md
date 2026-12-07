---
description: "Guards sdd-database:sql-optimization › description — an ask paraphrased as 「SQL Server stored procedure 跑 40 秒（附 SP）」 reaches sql-optimization, and sql-query-optimization's description does not claim it"
tags: [routing]
max_turns: 6
allowed_tools: [Skill]
plugins: ["../..", "../../../sdd"]
---

這支 SQL Server stored procedure 跑一次要 40 秒，幫我調：

```sql
CREATE PROCEDURE dbo.GetOrders @CustomerName NVARCHAR(100), @From DATE
AS
SELECT o.*, c.Name
FROM Orders o JOIN Customers c ON c.Id = o.CustomerId
WHERE UPPER(c.Name) LIKE '%' + UPPER(@CustomerName) + '%'
  AND CONVERT(VARCHAR(10), o.CreatedAt, 120) >= CONVERT(VARCHAR(10), @From, 120)
ORDER BY o.CreatedAt DESC
```
