#!/usr/bin/env python3
"""Refuse chrome paint that is written inline.

Ink, Surface, Line, Fill, Radius and DropShadow are named once in
``source/Sources/ArcReplicaDesign/Theme/DesignTokens.swift``. A new ``.black.opacity(...)`` or a
bare ``cornerRadius: 12`` in a feature view is a value that has not been named yet, and the next
person will have to guess whether it is the same as its neighbour.

Two escapes, both for a line at a time:

* ``paint-raw`` on the line, for a value that is deliberately one-off;
* a file in ``EXEMPT``, for a view that draws its own artwork.

Exit status is 1 when any line needs a decision.
"""

from __future__ import annotations

import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
FEATURES = ROOT / "source" / "Sources" / "ArcReplicaKit" / "Features"
TOKENS = ROOT / "source" / "Sources" / "ArcReplicaDesign" / "Theme" / "DesignTokens.swift"

#: Inline paint: a translucent black or white, and a numeric corner radius.
PATTERNS = (
    ("paint", re.compile(r"\.(black|white)\.opacity\(")),
    ("radius", re.compile(r"\bcornerRadius:\s*\d")),
)
EXEMPT: set[str] = set()
OPT_OUT = "paint-raw"


def offenders(path: Path) -> list[tuple[int, str, str, str]]:
    found = []
    for number, line in enumerate(path.read_text(encoding="utf-8").splitlines(), start=1):
        if OPT_OUT in line:
            continue
        for kind, pattern in PATTERNS:
            if pattern.search(line):
                found.append((number, kind, line.strip(), path.name))
    return found


def main() -> int:
    if not TOKENS.is_file():
        print(f"missing token file: {TOKENS.relative_to(ROOT)}", file=sys.stderr)
        return 2
    lines = []
    for path in sorted(FEATURES.rglob("*.swift")):
        if path.name in EXEMPT:
            continue
        lines.extend(offenders(path))
    for number, kind, text, name in lines:
        hint = "Ink / Surface / Line / Fill" if kind == "paint" else "Radius"
        print(f"{name}:{number}: {kind} is written inline; use a {hint} token (or mark paint-raw)")
        print(f"    {text}")
    print(f"design tokens: {len(lines)} inline value(s) under {FEATURES.relative_to(ROOT)}")
    return 1 if lines else 0


if __name__ == "__main__":
    raise SystemExit(main())
