#!/usr/bin/env bash
# Runs the axiom audit and compares it with the saved output. See README.md.
# With --update, replaces the saved output instead.
set -euo pipefail
cd "$(dirname "$0")/.."

lake build --wfail --quiet RstV1 CatalogueCheck CompareRunner

# Recheck every compiled proof with Lean's kernel.
modules=(CatalogueCheck CompareRunner RstV1)
for file in RstV1/*.lean; do modules+=("RstV1.$(basename "$file" .lean)"); done
lake env leanchecker "${modules[@]}"
echo "kernel recheck: passed, ${#modules[@]} modules"

if [ "${1:-}" = --update ]; then
  lake env lean audit/Audit.lean > audit/output.txt
  echo "saved output updated"
else
  lake env lean audit/Audit.lean | diff audit/output.txt -
  echo "axiom audit: passed, output identical to audit/output.txt"
fi
