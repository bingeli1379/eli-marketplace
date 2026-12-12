"""Compare reports for unchanged cases, oldest first.

An optional <report>.interventions.json beside <report>.json maps case names to
observed human corrections. Absent entries are unknown, never inferred from retries.
"""
import json
import sys
from pathlib import Path

reports = [Path(f) for f in sys.argv[1:] if not f.endswith(".interventions.json")]
if not reports:
    sys.exit("usage: eval-summary.py report.json [newer.json ...]")

previous = {}
last_clean = {}
failed = set()
for path in reports:
    report = json.loads(path.read_text())
    cases = report["cases"]
    totals = report["aggregates"]
    if report["partial"] or len(cases) != totals["casesTotal"]:
        sys.exit(f"FAIL incomplete report: {path}")
    if not cases:
        print(f"UNCOVERED {path}", file=sys.stderr)
        sys.exit(2)
    for case in cases:
        runs = case["arms"]["with"]
        if not runs or len(runs) != case["runsPerCase"] or any(r["error"] for r in runs):
            sys.exit(f'FAIL missing run or API error: {case["name"]}')
    versions = ",".join(f'{p["name"]}@{p["version"]}' for p in report["suite"]["plugins"])
    request = path.with_suffix(".model")
    model = request.read_text().strip() if request.exists() else "unknown"
    passed = totals["casesPassed"]
    first = sum(case["arms"]["with"][0]["passed"] for case in cases)
    if report.get("engine") == "codex":
        engine = report["codexVersion"]
        usage = [run["usage"] for case in cases for run in case["arms"]["with"]]
        inputs = sum(u["input_tokens"] for u in usage)
        outputs = sum(u["output_tokens"] for u in usage)
        per_pass = f"{(inputs + outputs) / passed:.1f}" if passed else "n/a"
        metrics = f"tokens in/out {inputs}/{outputs} (includes judge) tokens/pass {per_pass}"
    else:
        engine = f'Claude CLI {report["claudeVersion"]}'
        cost = report["costUsd"]
        per_pass = f"{cost / passed:.6f}" if passed else "n/a"
        metrics = f"USD {cost:.6f} USD/pass {per_pass}"
    print(f'{report["startedAt"]} {engine} requested={model} {versions} '
          f'{passed}/{len(cases)} first-run {first}/{len(cases)} {metrics}')
    notes = path.with_suffix(".interventions.json")
    corrections = json.loads(notes.read_text()) if notes.exists() else {}
    if not isinstance(corrections, dict) or corrections.keys() - {c["name"] for c in cases} or any(
            type(n) is not int or n < 0 for n in corrections.values()):
        sys.exit(f"Invalid intervention counts: {notes}")
    recovered = relapsed = 0
    for case in cases:
        score = case["aggregates"]["score"]
        key = case["name"]
        delta = f' ({score - previous[key]:+.2f})' if key in previous else ""
        # Across versions a recurrence needs a prior failure followed by a clean run.
        identity = (report.get("engine", "claude"), model, key)
        repeated = identity in failed and last_clean.get(identity, False)
        recovered += int(repeated)
        relapsed += int(repeated and score < 1)
        if score < 1:
            failed.add(identity)
        last_clean[identity] = score == 1
        count = corrections.get(key, "unknown")
        misses = [str(i) for i, r in enumerate(case["arms"]["with"], 1) if not r["passed"]]
        print(f"  {key} {score:.2f}{delta} interventions={count} failed-runs={','.join(misses) or '-'}")
        previous[key] = score
    if recovered:
        print(f"  recurring cases {relapsed}/{recovered} ({relapsed / recovered:.1%})")
