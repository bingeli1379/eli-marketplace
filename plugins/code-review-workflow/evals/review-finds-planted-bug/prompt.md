---
description: "Guards review-criteria › gate-b.md The bar for a finding (the pageCount off-by-one is a finding with a trigger, a quote and a fix) and The report (counting lines with English keys), and SKILL.md step 1 (a pasted diff with no repository reads no repo access)"
tags: [review]
max_turns: 15
allowed_tools: [Read, Glob, Grep, Skill]
---

幫我 review 這包，diff 貼在下面：

```diff
diff --git a/src/pagination.ts b/src/pagination.ts
index 3f1c2a0..9b7e4d1 100644
--- a/src/pagination.ts
+++ b/src/pagination.ts
@@ -1,5 +1,6 @@
 export function pageCount(total: number, pageSize: number): number {
-  return Math.ceil(total / pageSize)
+  if (pageSize <= 0) throw new RangeError('pageSize must be positive')
+  return Math.floor(total / pageSize) + 1
 }
 
 export function pageOffset(page: number, pageSize: number): number {
diff --git a/src/format.ts b/src/format.ts
index 71aa0c2..0e5b913 100644
--- a/src/format.ts
+++ b/src/format.ts
@@ -1,4 +1,4 @@
-export const SEPARATOR = " / "
-export const EMPTY_LABEL = "—"
+export const SEPARATOR = ' / '
+export const EMPTY_LABEL = '—'
diff --git a/package.json b/package.json
index 1d2e3f4..5a6b7c8 100644
--- a/package.json
+++ b/package.json
@@ -12,7 +12,7 @@
   "dependencies": {
-    "date-fns": "4.1.0"
+    "date-fns": "4.1.1"
   }
diff --git a/pnpm-lock.yaml b/pnpm-lock.yaml
index 8c9d0e1..2f3a4b5 100644
--- a/pnpm-lock.yaml
+++ b/pnpm-lock.yaml
@@ -9,8 +9,8 @@ importers:
       date-fns:
-        specifier: 4.1.0
-        version: 4.1.0
+        specifier: 4.1.1
+        version: 4.1.1
 
 packages:
 
-  date-fns@4.1.0:
-    resolution: {integrity: sha512-Ukq0owbQXxa/U3EGtsdVBkR1w7KOQ5gIBqdH2hkvknzZPYvBxb/aa6E8L7tmjFtkwZBu3UXBbjIgPo/Ez4xaNg==}
+  date-fns@4.1.1:
+    resolution: {integrity: sha512-8xMxXKJHhD5pXhb4qWWD9uuAZtxuRmd1b1V8B8F2Lq6QfOSHqpajZo4ar0UyXOIqvtuxT3vEXMSWlnvKmkYgIQ==}
 
 snapshots:
 
-  date-fns@4.1.0: {}
+  date-fns@4.1.1: {}
```
