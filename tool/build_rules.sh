#!/usr/bin/env bash
# Joins firestore/*.rules, in name order, into firestore.rules.
# Edit the fragments, run this, and commit both.
# With --check, fails if firestore.rules is out of date.
set -euo pipefail
cd "$(dirname "$0")/.."
export LC_ALL=C
if [ "${1:-}" = "--check" ]; then
  if ! cat firestore/*.rules | cmp -s - firestore.rules; then
    echo "::error file=firestore.rules::firestore.rules is out of sync. Run bash tool/build_rules.sh"
    exit 1
  fi
else
  cat firestore/*.rules > firestore.rules
fi
