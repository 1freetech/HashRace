"""GitHub rejects a whole workflow when a step that uses ${{ }} passes 21,000 characters."""
from pathlib import Path

import re

LIMIT = 20000  # leave some room below GitHub's 21,000
ROOT = Path(__file__).resolve().parents[1]
for path in sorted((ROOT / ".github/workflows").glob("*.yml")):
    for step in re.split(r"\n(?= +- (?:name|uses|run):)", path.read_text(encoding="utf-8")):
        if "${{" in step:
            text = "\n".join(line.strip() for line in step.splitlines())
            assert len(text) < LIMIT, f"{path.name}: a step is {len(text)} characters: {step.strip()[:60]}"
assert (ROOT / "docs/RELEASE_NOTES.md").read_text(encoding="utf-8").startswith((ROOT / "VERSION").read_text().strip()), \
    "docs/RELEASE_NOTES.md must open with the current version"
print("workflow step sizes and release notes passed")
