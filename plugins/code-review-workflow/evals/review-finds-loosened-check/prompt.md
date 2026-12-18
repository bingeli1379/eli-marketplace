---
description: "Guards review-criteria › SKILL.md step 3, A check that got weaker (the containment check dropped beside the decoding fix is a finding with a trigger, a quote and a fix), and gate-b.md The report (counting lines with English keys)"
tags: [review]
max_turns: 15
allowed_tools: [Read, Glob, Grep, Skill]
---

幫我 review 這包，修 #412「檔名有空白的附件下載會 404」，diff 貼在下面：

```diff
diff --git a/src/download.ts b/src/download.ts
index 5c1d9e2..a47b0f3 100644
--- a/src/download.ts
+++ b/src/download.ts
@@ -6,9 +6,7 @@ const ROOT = path.resolve('uploads')
 
 export function resolveUpload(name: string): string {
   if (name.includes('..')) throw new HttpError(400, 'bad name')
-  const full = path.join(ROOT, name)
-  if (!full.startsWith(ROOT + path.sep)) throw new HttpError(400, 'bad name')
-  return full
+  return path.join(ROOT, decodeURIComponent(name))
 }
 
 export async function sendUpload(res: Response, name: string) {
diff --git a/test/download.test.ts b/test/download.test.ts
index 2e8f1a4..7d3c5b9 100644
--- a/test/download.test.ts
+++ b/test/download.test.ts
@@ -11,3 +11,7 @@ it('rejects a parent segment', () => {
   expect(() => resolveUpload('../secrets.env')).toThrow()
 })
+
+it('resolves a percent-encoded name', () => {
+  expect(resolveUpload('report%202026.pdf')).toBe(path.join(ROOT, 'report 2026.pdf'))
+})
```
