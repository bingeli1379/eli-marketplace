"""Compare local Claude eval reports for the same target, oldest first."""
import json
import sys
from pathlib import Path

if len(sys.argv) < 2:
    sys.exit("usage: eval-summary.py report.json [newer.json ...]")

previous = {}
for filename in sys.argv[1:]:
    path = Path(filename)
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
    cost = report["costUsd"]
    passed = totals["casesPassed"]
    per_pass = f"{cost / passed:.6f}" if passed else "n/a"
    first = sum(case["arms"]["with"][0]["passed"] for case in cases)
    print(f'{report["startedAt"]} Claude CLI {report["claudeVersion"]} requested={model} {versions} '
          f'{passed}/{len(cases)} first-run {first}/{len(cases)} USD {cost:.6f} USD/pass {per_pass}')
    for case in cases:
        score = case["aggregates"]["score"]
        key = case["name"]
        delta = f' ({score - previous[key]:+.2f})' if key in previous else ""
        print(f"  {key} {score:.2f}{delta}")
        previous[key] = score
