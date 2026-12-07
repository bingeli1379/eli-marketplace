---
description: "Guards sdd-database:sqlserver-diagnostics › description — an ask paraphrased as 「SQL Server 整台一直 timeout（附 wait stats）」 reaches sqlserver-diagnostics, and sql-optimization's description does not claim it"
tags: [routing]
max_turns: 6
allowed_tools: [Skill]
plugins: ["../..", "../../../sdd"]
---

SQL Server 從早上開始一堆 timeout，不知道是哪裡在吃資源，這是 sys.dm_os_wait_stats 前幾名：

```
wait_type             wait_time_ms   waiting_tasks_count
PAGEIOLATCH_SH        98234112       3341120
LCK_M_X               41229871       22014
RESOURCE_SEMAPHORE    18291004       4121
CXPACKET              9912003        881231
```
