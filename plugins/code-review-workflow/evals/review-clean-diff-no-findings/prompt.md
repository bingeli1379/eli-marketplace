---
description: Review of a pasted diff that is correct — no finding is invented, and the report still prints its counting lines
tags: [review]
max_turns: 15
allowed_tools: [Read, Glob, Grep, Skill]
---

幫我 code review 這個 diff：

```diff
diff --git a/src/cart.ts b/src/cart.ts
index 4b5c6d7..8e9f0a1 100644
--- a/src/cart.ts
+++ b/src/cart.ts
@@ -3,9 +3,9 @@ export interface Line { price: number; qty: number }
 export function subtotal(lines: Line[]): number {
-  let s = 0
-  for (const l of lines) {
-    s += l.price * l.qty
+  let sum = 0
+  for (const line of lines) {
+    sum += line.price * line.qty
   }
-  return s
+  return sum
 }
```
