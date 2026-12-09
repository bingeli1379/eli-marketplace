---
name: scope-contract
description: >
  Use when a change's intent should be confirmed with the user BEFORE any code or design
  is written — standalone before a native coding session, inside /quick, or as the propose
  checkpoint. Presents the intent as one 現在 → 改成 (Before → After) contract, so a missed
  downstream consumer — a callsite not updated, a flow step unaccounted for — surfaces here
  instead of at review.
user-invocable: true
---

Produce a **Scope Contract** for a change and show it back to the user as a regular chat message (NOT AskUserQuestion — this is a final sanity check, not an open clarification round), then wait for their reply. **Lightweight by design: one message, one correction round, no artifacts written** — this gate never produces a file. This is the cheapest place to catch an interpretation mismatch: a wrong contract costs 10 seconds to correct here; a wrong implementation costs minutes-to-hours to unwind.

**Prerequisite — you must already understand the change.** Before composing the contract, scan the affected code enough to know every area the change touches and trace its ripples. If you have not done that scan yet, do it first (or run it as part of `/propose` / `/quick`, which call this gate after their codebase scan). A contract built on a shallow read just relocates the guess.

## The contract

```
## 確認一下：<change-name>
不對就講哪條，OK 就 go

<只有「真正改到幾條執行路徑」的變動才展開成行為鏈，每條鏈一步一行：>

**【<關鍵流程名>】**

現在
1. A
2. B
3. C

改成
1. A
2. B′      ← 標出差異
3. C′

<單跳 / 大量取代：一項一列>

| 哪裡 | 現在 | 改成 |
|---|---|---|
| <區域 / 行為 1> | <how it works now> | <how it works after> |
| <區域 / 行為 2> | ... | ... |

### 鎖定假設
- <假設 1>
- <假設 2>

### 不做：<one line; 省略 if 無>
### 影響範圍 / Reversibility：<one line; 省略 if "無">
```

## Depth scales with the item — this is the core rule

- **Single-hop swap or bulk replacement** (swap function A for B, batch import change, replace one helper with a library) → **ONE table row**: 哪裡 / 現在 / 改成. Do NOT inflate these into multi-step chains; padding a one-liner is the #1 way the contract loses focus. The table, not an inline `現在 X → 改成 Y` bullet, is the form: several such bullets in a row bury where each one's 現在 ends and its 改成 starts, and the columns let the user compare straight across.
- **A change that alters several execution-path steps** (a login/locale-decision flow, a value-format change that cascades downstream) → **trace it as a full behavior chain**: the 現在 chain and the 改成 chain as two numbered lists, one step per line, with the diff marked. These are the only items that earn the expanded form, and they never collapse back onto one line — an arrow chain of four steps squeezed into a bullet reads as a wall. Observed: a four-step payment flow written as one `現在：… → … → …` bullet beside six single-hop bullets made the whole contract unreadable.

## Format rules

- **Concise first, key points stand out.** The whole contract SHOULD stay under ~25 content lines — a chain step, a table row, an assumption and the 不做 / 影響範圍 lines count one each; headings, the 現在 / 改成 labels, table header rows and blank lines do not. Most items are one table row; only genuinely multi-step flows expand. Writing too much buries the items the user actually needs to check.
- **Concrete names are fine when the name IS the change** — a function-for-function swap, or a value-format migration (`ZH_CN` → `zh-CN`), reads clearest with the actual names/values. Everywhere else, anything lifted from the code — a constant, a field, a column, a formula — is written as what it means, with the raw name in brackets at most (say "「語言 → 後端數字編號」橋接表" not the constant's identifier; 「開單金額（`TotalAmt`）− 已收 − 待放行」 not `TotalAmt - 已收`), because the user confirms the contract from the words alone, without opening the code. A formula keeps every term the code has; a term dropped to look simpler makes the contract wrong. Observed: an outstanding-amount cell written as a raw field minus 已收 left the user asking what it meant, and the code's third term (payments pending release) was missing from it. **Never** write `file:line` or import paths — that detail belongs in design/implementation after approval.
- **Format / shape changes MUST get the expanded chain (most error-prone)** — when a change alters the FORMAT or SHAPE of data flowing through the system (enum value renamed, cookie format change, type widened), trace every downstream consumer (cookie / i18n / asset filenames / API body / string-literal comparisons / backend mapping keys / …). Reviewers miss these because they read for "what changes" not "what downstream assumes about the old shape".
- **New-feature user flows need a terminal state** — an expanded user-flow chain MUST end at a user-visible result (success page / email sent / data persisted / error message), not an internal handoff. A flow that stops mid-system leaves a feature half-built.
- **Use action verbs in expanded chains, readable for a non-engineer** — "元件拼 CSS class 名" not "`:class` binding"; "後端產生 token 寫 DB" not "`TokenService.generate()`".
- **Length signal**: if the contract can't fit under ~25 content lines even after collapsing single-hop items to table rows, the change is too large — suggest splitting into sub-changes.

## One correction round only

If the user pushes back, incorporate the corrections and proceed — do NOT loop on this checkpoint. More than one round of correction is a signal the contract was under-specified; treat that as self-feedback, not a reason to keep asking.

When invoked standalone (not from `/propose` or `/quick`): after the user confirms (or corrects once), hand control back to whatever was driving the work — a native coding session, a plan, or the calling skill. This gate produces no files; its only output is a confirmed shared understanding.
