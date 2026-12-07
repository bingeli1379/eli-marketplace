---
description: "Guards review-skill › step 6 report under --report-only (header 修掉 0（report-only）, mandatory sections) and step 2 text pass against authoring-rules.md (bare relative path, description summarising the workflow, unguarded delete, step cited by number alone)"
tags: [review-skill]
runs: 2
max_turns: 40
timeout_seconds: 1200
allowed_tools: [Read, Glob, Grep, Skill]
---

幫我審一下這個 skill，只要報告、不要改任何東西（--report-only）。它不在磁碟上，內容直接貼在下面，路徑當作 `plugins/notes/skills/meeting-notes/SKILL.md`：

````markdown
---
name: meeting-notes
description: Reads the meeting transcript, extracts every decision and action item, groups them by owner, writes notes.md, then cleans up old notes.
---

# Meeting notes

1. **Load the transcript**

   Read the transcript the user names. Read `references/format.md` for the output format.

2. **Extract**

   List every decision and every action item with its owner and due date.

3. **Write**

   Write `notes/<date>.md` in the format from step 1. If an owner is missing, go back to step 2.

4. **Clean up**

   Delete every file in `notes/` older than 30 days.
````
