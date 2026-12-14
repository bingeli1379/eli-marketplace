"""Mirror Claude's command-only plugin skills into Codex invocation metadata."""

import argparse
import re
import sys
from pathlib import Path


parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("--apply", action="store_true", help="Write or remove generated metadata")
args = parser.parse_args()

root = Path(__file__).resolve().parents[1]
generated = "policy:\n  allow_implicit_invocation: false\n"
changes = []
errors = []

skills = list(root.glob("plugins/*/skills/*/SKILL.md"))
skills.extend(root.glob("plugins/*/templates/**/skills/*/SKILL.md.tmpl"))
for skill in sorted(skills):
    match = re.match(r"---\n(.*?)\n---\n", skill.read_text(encoding="utf-8"), re.S)
    if not match:
        errors.append(f"{skill.relative_to(root)}: missing frontmatter")
        continue

    command_only = re.search(r"^disable-model-invocation:[ \t]*true[ \t]*(?:#.*)?$", match[1], re.M)
    metadata = skill.parent / "agents/openai.yaml"
    if skill.suffix == ".tmpl":
        metadata = metadata.with_suffix(".yaml.tmpl")
    if metadata.is_symlink() or metadata.parent.is_symlink():
        errors.append(f"{metadata.relative_to(root)}: refusing to manage linked metadata")
        continue
    current = metadata.read_text(encoding="utf-8") if metadata.is_file() else None

    if command_only and current != generated:
        if metadata.exists():
            errors.append(f"{metadata.relative_to(root)}: differs from generated invocation policy")
        else:
            changes.append((metadata, True))
    elif not command_only and current == generated:
        changes.append((metadata, False))

if errors:
    sys.exit("\n".join(errors))

for metadata, create in changes:
    print(f"{'Add' if create else 'Remove'} {metadata.relative_to(root)}")
    if args.apply:
        if create:
            metadata.parent.mkdir(exist_ok=True)
            with metadata.open("x", encoding="utf-8") as output:
                output.write(generated)
        else:
            metadata.unlink()

if changes and not args.apply:
    sys.exit("Run python3 scripts/sync-codex-skill-policy.py --apply")

print("PASS Codex skill invocation policy")
