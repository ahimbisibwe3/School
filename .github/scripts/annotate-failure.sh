#!/usr/bin/env bash
# Usage: annotate-failure.sh <title> <logfile>
# Emits one ::error annotation holding the error lines and tail of a log, so a
# failed step can be diagnosed from the check-run annotations API.
title="$1"; log="$2"
{
  # Failed Dart tests (with their reasons) come first, ahead of the long list
  # of passes, so the 4096-character annotation keeps them.
  echo "=== FAILED TESTS ==="
  grep -E -A6 "%E2%9D%8C|❌|\[E\]|Some tests failed" "$log" | grep -v -E "^--$|%E2%9C%85|✅" | cut -c1-220 | head -45
  # Mocha's pass/fail summary (with the names of failing tests) goes first:
  # the annotation is truncated, and the summary is otherwise buried under
  # thousands of Firestore stream lines.
  echo "=== DART ERRORS ==="
  grep -E "\.dart:[0-9]+:[0-9]+: (Error|Context):" "$log" | sed 's/^\[[^]]*\] *//' | sort -u | head -25
  echo "=== TEST SUMMARY ==="
  awk '/ passing/{f=1} f' "$log" | grep -v -E "GrpcConnection|evaluation error|^false for" | head -40
  echo "=== TAIL ==="
  grep -v -E "GrpcConnection|evaluation error|^false for" "$log" | tail -40
  echo "=== GRADLE FAILURE BLOCK ==="
  grep -n -m 1 -A 30 "FAILURE: Build failed" "$log" | grep -v -E "Invalid signature|Signature is ignored|Validation error" | head -45
  echo "=== R8 / MISSING CLASSES ==="
  grep -n -E "ERROR: R8|Missing class|missing_rules|minifyReleaseWithR8|Execution failed for task" "$log" | grep -v -E "Invalid signature|Signature is ignored" | head -15
  echo "=== ERROR LINES ==="
  grep -v -E "GrpcConnection|evaluation error|^false for|skipping|not found" "$log" | grep -v -E "Invalid signature|Signature is ignored|Validation error|R8: " | grep -n -E "^e: |error:|Error:|What went wrong|FAILURE|Execution failed|Could not|Unresolved|Exception|failing|AssertionError|FAIL" | head -30
} > /tmp/summary.txt
msg=$(python3 -c "import urllib.parse;print(urllib.parse.quote(open('/tmp/summary.txt').read()[:12000],safe=' /:.,;()[]{}<>=-_\\'\"'))")
echo "::error title=${title}::${msg}"
