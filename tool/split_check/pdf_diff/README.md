# PDF byte-for-byte check

`resultPdf` is plain Dart, so the original and the new code can be run side by side
and their output compared. `run.dart` writes 144 PDFs (0-3 sections, 0-45 rows,
with/without logo, photo, signatures, long wrapped text; 44 are multi-page).

1. Check out the original commit as a worktree (`git worktree add /tmp/wtA 7560256`).
2. For each tree write a `package_config.json` mapping `configsch_mobile_app` to the tree
   and `cloud_firestore` to `tool/split_check/pdf_diff/stub/`.
3. `dart --packages=<config> tool/split_check/pdf_diff/run.dart <outdir>` for each tree,
   then `cmp` every `case_N.pdf`.

Result on commit 5ade78d: 144 of 144 identical.
