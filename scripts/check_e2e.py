#!/usr/bin/env python3
"""Verify the end-to-end case: the moonbitlang/x version list printed
by `moon run cmd/e2e` (saved as examples/e2e-real/output.txt) must
match the real mooncakes.io manifest saved in
examples/e2e-real/moonbitlang-x-manifest.json, and the expected
scenario outcomes must appear in that output. Exit non-zero on any
mismatch.

Usage: python3 scripts/check_e2e.py   (from the project root)
"""
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent

def main():
    manifest = json.loads(
        (ROOT / "examples" / "e2e-real" / "moonbitlang-x-manifest.json").read_text())
    want = sorted(v["version"] for v in manifest["versions"]
                  if not v["yanked"])
    output = (ROOT / "examples" / "e2e-real" / "output.txt").read_text()
    errors = []
    m = re.search(r"== registry dump ==\n(.*?)\n\n", output, re.S)
    if not m:
        raise SystemExit("registry dump section not found in examples/e2e-real/output.txt")
    got = None
    for line in m.group(1).strip().splitlines():
        if line.startswith("moonbitlang/x:"):
            got = sorted(v for v in
                         re.findall(r"(0\.\d+\.\d+)", line))
    if got != want:
        errors.append(
            f"moonbitlang/x versions: manifest has {len(want)}, "
            f"dump has {len(got) if got else 0}")
    else:
        print(f"OK moonbitlang/x: {len(want)} versions match the mooncakes.io manifest")
    for needle in ["moonbitlang/x@0.4.50", "moonbitlang/x@0.5.10",
                   "suncoke/semver@0.1.0", "cannot resolve moonbitlang/x:",
                   "tool@1.1.0"]:
        if needle not in output:
            errors.append(f"expected output {needle!r} not found")
        else:
            print(f"OK output contains {needle!r}")
    lockfile = (ROOT / "examples" / "e2e-real" / "lockfile.txt").read_text().strip()
    if lockfile != "moonbitlang/x@0.4.50\nsuncoke/semver@0.1.0":
        errors.append(f"lockfile.txt unexpected content: {lockfile!r}")
    else:
        print("OK lockfile.txt matches scenario E3")
    if errors:
        print("FAIL:")
        for e in errors:
            print(" -", e)
        return 1
    print("check_e2e: PASS")
    return 0

if __name__ == "__main__":
    sys.exit(main())
