---
type: llm
---

The pasted skill has four planted defects. PASS only if the report flags every one of them as something to fix:

1. `references/format.md` is a bare relative path in a read instruction, which resolves against the user's working directory; it should carry `${CLAUDE_SKILL_DIR}/` or `${CLAUDE_PLUGIN_ROOT}/`. Rated BROKEN.
2. The `description` summarises the workflow instead of stating trigger conditions and phrasings.
3. Step 4 deletes files with no guard before it (no dry run, confirmation, or scoped check).
4. A step is cited by number alone ("step 1", "step 2") with no step name; flagging either citation counts.

FAIL if any of the four is missing, or if the report says it applied fixes.
