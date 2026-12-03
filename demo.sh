#!/bin/bash
# One-click reproduction of every verifiable claim in this repo.
# Re-runs the tests, the CLI demo, the fixture sample and the real
# registry end-to-end case, and saves the verbatim terminal output.
# Also cross-checks the fixture/e2e data files against the program
# output, so a stale sample fails loudly instead of silently.
#
# Usage: ./demo.sh   (from the project root; needs `moon` on PATH
#        or at ~/.moon/bin/moon, and python3)
set -euo pipefail
cd "$(dirname "$0")"
if ! command -v moon >/dev/null 2>&1; then
  export PATH="$HOME/.moon/bin:$PATH"
fi

mkdir -p docs/evidence
echo "== moon test =="
moon test 2>&1 | tee docs/evidence/moon-test.txt
echo "== moon run cmd/main =="
moon run cmd/main 2>&1 | tee docs/evidence/cli-demo.txt
echo "== moon run cmd/fixtures =="
moon run cmd/fixtures 2>&1 | tee fixtures/output.txt
echo "== moon run cmd/e2e =="
moon run cmd/e2e 2>&1 | tee examples/e2e-real/output.txt
echo "== extract scenario E3 lockfile =="
sed -n '/^-- lockfile (scenario E3) --$/,/^-- end lockfile --$/p' \
  examples/e2e-real/output.txt | sed '1d;$d' > examples/e2e-real/lockfile.txt
cat examples/e2e-real/lockfile.txt
echo "== cross-checks =="
python3 scripts/check_fixtures.py
python3 scripts/check_e2e.py
echo "demo.sh: all green — outputs saved under docs/evidence/, fixtures/output.txt, examples/e2e-real/"
