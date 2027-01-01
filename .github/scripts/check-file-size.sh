#!/usr/bin/env bash
# Warns about source files over 300 lines. Generated and test files are skipped.
# Warning only for now; make it fail once the splits in the refactor plan are done.
limit=300
git ls-files '*.dart' '*.js' '*.rules' '*.sh' |
  grep -vE '(^|/)(test|rules-tests)/|\.g\.dart$|\.freezed\.dart$|firebase_options\.dart$|^firestore\.rules$' |
  while IFS= read -r f; do
    n=$(wc -l < "$f")
    if [ "$n" -gt "$limit" ]; then
      echo "::warning file=$f::$f has $n lines (limit $limit)"
    fi
  done
