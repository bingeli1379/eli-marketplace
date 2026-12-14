# issue-tracing

On-call triage assistant for Claude Code and Codex.

## Install

For [Codex](../../README.md#codex), run `codex plugin add issue-tracing@eli-marketplace` and select `$issue-tracing:issue-tracing`. The session needs Elasticsearch MCP for log queries. Grafana MCP adds dashboard and alert access. Check availability in the active session, as a configured server can be disabled. Claude Code installation follows.

```
/plugin marketplace add bingeli1379/eli-marketplace
/plugin install issue-tracing@eli-marketplace
```

## Skills

### `/issue-tracing` — Incident Triage

Takes a Grafana or Kibana/ELK URL (or an alert description) and produces a structured
**Root Cause / Impact / How to Resolve / Unknowns** report in both Traditional Chinese and English.

- Step-by-step SOP with rules and gates the agent clears on its own before advancing — it checks in only for a decision or data it cannot reach
- Cross-project drill-down, infra-metric correlation, and Elasticsearch query helpers via reference docs
- Times in user-facing output use GMT+8 (Asia/Taipei)
