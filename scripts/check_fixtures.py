#!/usr/bin/env python3
"""Verify the fixtures mirror: fixtures/registry.json must match the
registry dump printed by `moon run cmd/fixtures` (saved as
fixtures/output.txt), and the expected scenario outcomes must appear
in that output. Exit non-zero on any mismatch.

Usage: python3 scripts/check_fixtures.py   (from the project root)
"""
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent

def canonical_range(r):
    """Render a caret range the way Range::to_string does, so the
    JSON shorthand (^1.0.0) compares equal to the dump's canonical
    form (>=1.0.0 <2.0.0-0). Only ^ ranges appear in the fixture deps."""
    m = re.fullmatch(r"\^(\d+)\.(\d+)\.(\d+)", r)
    if not m:
        return r
    major, minor, patch = (int(x) for x in m.groups())
    if major > 0:
        upper = f"{major + 1}.0.0"
    elif minor > 0:
        upper = f"0.{minor + 1}.0"
    else:
        upper = f"0.0.{patch + 1}"
    return f">={major}.{minor}.{patch} <{upper}-0"

def parse_dump(text):
    """Parse the '== registry dump ... ==' section into
    {name: [(version, [(dep, range), ...]), ...]}."""
    m = re.search(
        r"== registry dump \(mirrors fixtures/registry\.json\) ==\n(.*?)\n\n",
        text, re.S)
    if not m:
        raise SystemExit("registry dump section not found in fixtures/output.txt")
    out = {}
    for line in m.group(1).strip().splitlines():
        name, rest = line.split(":", 1)
        entries = []
        for chunk in rest.strip().split(","):
            chunk = chunk.strip()
            if not chunk:
                continue
            ver = chunk.split(" ", 1)[0]
            deps = re.findall(r"\[(\S+) ([^\]]+)\]", chunk)
            entries.append((ver, deps))
        out[name.strip()] = entries
    return out

def main():
    fixture = json.loads((ROOT / "fixtures" / "registry.json").read_text())
    output = (ROOT / "fixtures" / "output.txt").read_text()
    dump = parse_dump(output)
    errors = []
    for pkg in fixture["packages"]:
        name = pkg["name"]
        want = [(v["version"],
                 [(d["name"], canonical_range(d["range"])) for d in v["deps"]])
                for v in pkg["versions"]]
        got = dump.get(name)
        if got != want:
            errors.append(f"{name}: JSON {want} != dump {got}")
        else:
            print(f"OK {name}: {len(want)} versions match fixtures/registry.json")
    # Expected scenario outcomes, verbatim from the real run.
    for needle in ["http@1.1.0", "tls@1.1.0", "json@1.1.0",
                   "json@1.1.0-beta.2", "cannot resolve log:"]:
        if needle not in output:
            errors.append(f"expected output {needle!r} not found")
        else:
            print(f"OK output contains {needle!r}")
    if errors:
        print("FAIL:")
        for e in errors:
            print(" -", e)
        return 1
    print("check_fixtures: PASS")
    return 0

if __name__ == "__main__":
    sys.exit(main())
