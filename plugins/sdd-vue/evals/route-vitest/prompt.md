---
description: "Guards sdd-vue:vitest › description 'Load it even for Vitest behaviour you could answer from memory' — an ask paraphrased as 「用 Vitest 寫 benchmark 比較兩個排序函式（附函式）」 reaches vitest, and vue-testing-best-practices's description does not claim it"
tags: [routing]
max_turns: 6
allowed_tools: [Skill]
plugins: ["../..", "../../../sdd"]
---

用 Vitest 幫我寫個 benchmark，比較這兩個排序哪個快：

```ts
export const sortA = (xs: number[]) => [...xs].sort((a, b) => a - b)
export const sortB = (xs: number[]) => Float64Array.from(xs).sort()
```
