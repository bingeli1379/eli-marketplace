---
description: "Guards sdd-database:mongodb-schema-design › description — an ask paraphrased as 「MongoDB 訂單明細要 embed 還是拆（附 document）」 reaches mongodb-schema-design, and database-schema-design's description does not claim it"
tags: [routing]
max_turns: 6
allowed_tools: [Skill]
plugins: ["../..", "../../../sdd"]
---

MongoDB 的訂單 document 現在長這樣，明細有時候會到上千筆，要繼續 embed 還是拆成另一個 collection？

```json
{
  "_id": "o_1001",
  "customerId": "c_42",
  "items": [
    { "sku": "A1", "qty": 2, "price": 120 },
    { "sku": "B7", "qty": 1, "price": 980 }
  ],
  "createdAt": "2026-12-01T10:00:00Z"
}
```
