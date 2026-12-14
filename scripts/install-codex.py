"""Install plugins and their local dependencies from the registered Codex marketplace."""

import argparse
import json
from pathlib import Path
import subprocess


root = Path(__file__).resolve().parents[1]
market = json.loads((root / ".agents/plugins/marketplace.json").read_text())
plugins = {entry["name"]: root / entry["source"]["path"] for entry in market["plugins"]}
parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("plugins", nargs="+", choices=sorted(plugins))
args = parser.parse_args()
order = []


def include(name, pending):
    if name in order:
        return
    if name in pending or name not in plugins:
        parser.error(f"invalid local dependency chain: {' -> '.join(pending + [name])}")
    manifest = json.loads((plugins[name] / ".claude-plugin/plugin.json").read_text())
    for dependency in manifest.get("dependencies", []):
        include(dependency, pending + [name])
    order.append(name)


for name in args.plugins:
    include(name, [])

listing = json.loads(subprocess.check_output(
    ["codex", "plugin", "list", "--json", "--available", "--marketplace", market["name"]]
))
entries = {row["name"]: row for row in listing["available"] + listing["installed"]
           if row["marketplaceName"] == market["name"]}
for name in order:
    if name not in entries:
        parser.error(f"{name} unavailable. Register this checkout with codex plugin marketplace add {root}")
    if entries[name]["installed"] and not entries[name]["enabled"]:
        parser.error(f"{entries[name]['pluginId']} is disabled. Enable it before installing this set.")

for name in order:
    if not entries[name]["installed"]:
        subprocess.run(["codex", "plugin", "add", entries[name]["pluginId"]], check=True)
