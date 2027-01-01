# Files that are risky to split (read before touching)

Kept by the agent doing step C onward. A file is listed when splitting it needs a code change
that `tool/split_check/check.py` / `check_c.py` cannot prove safe, or when it should be left alone.
Nothing here has been built by Flutter: the analyzer runs without Flutter packages, so Flutter and
Firestore types are unresolved and a wrong widget or Firestore call would not show up.

## How type C changes were checked
`DART=<dart> python3 tool/split_check/check_c.py <base>` (base = `c3871f3`, main before the split).
Analyzer message text must be unchanged (extra mentions of an already-unresolved class are accepted
and printed). LOST lines may only be old headers; ADDED lines may only be delegates, new function
headers and closing braces. A person reads those lines in the check output.
Still needed for every C/D/B change: `flutter analyze` and `flutter test` (or the Android debug
workflow) before this branch is merged.

## Do not split, or split only with a code change
- `lib/data/models/pending_action_pending_type.dart` (enum `PendingType`): enum values cannot be
  split across files, and `PendingType.fromWire` is a static used as `PendingType.fromWire(...)`.
  Moving it into an extension would force every caller to write `PendingTypeX.fromWire(...)`
  (code change in other files). Leave unless the enum values alone are small enough and a static
  delegate can stay in the enum.
- Any model with a static member that callers use as `Model.member` (e.g. `Placement.windowProblem`):
  the member must stay in the class as a delegate. Do not move statics to an extension.
- Models with a private named constructor (`UhpabAttempt._`): the top-level function in a part of
  the same library may call it, but keep the factory names and the const-ness unchanged.
- `StudentRecord.personKey`, `StudentRecord.isEnrolled`, `Circular.isDraft`: must stay in the class
  (moving them to an extension broke other files earlier; see README traps).

## Done with a code change worth a second look
- `lib/data/models/student_record.dart`: 181 to 111 lines (known-fields set, fromFirestore and archiveFields bodies moved to `student_record_read.dart`). Left at 111 on purpose: the 22 fields, their doc comments and the constructor must stay in the class, and `personKey`/`isEnrolled` may not move. Analyzer unchanged.
- `lib/data/models/pending_action_pending_type.dart` (145): left as is. The enum values alone are about 125 lines and cannot be split across files; `PendingType.fromWire` stays a static in the enum.
- `lib/providers/auth_provider.dart` (112): left as is. It holds only imports (24 lines), the part directives (9), the fields with their comments, and the constructor; fields and the constructor cannot move, and no method is left in the class to move. Reaching 100 would need comments deleted or parts merged, which the rules do not allow.
- `worker/test/_student_bearer_helpers.js` (226), `_uhpab_helpers.js` (161), `_worker_helpers.js` (153), `_circular_worker_helpers.js` (148): left as is. Each is one stateful module: `let` bindings (`docs`, `fees`, `students`, `mf`) that exported functions assign and the fake Firestore reads, RSA key pairs made once at load and shared by the token and the fake key endpoint, and one Miniflare instance. Splitting them across modules would need getters and setters for that state, or a rewrite into a class, which changes how every test file uses them. Only the 395 tests could prove it, and a mistake would show as flaky or order-dependent failures rather than a clear error.
- Worker test files that were split: tests inside one `describe` can depend on each other (state left by an earlier `it`). The splitter only separates `describe` blocks and, inside an oversize `describe`, `it` blocks; after splitting, all 395 tests pass with the same names. `public.test.js` was not split that way (its `it` blocks depend on each other): its setup moved to `_public_worker_helpers.js` instead.
- `rules-tests/test/12_phase_t_trash_and_the_semester_date.test.js` (313), `18_directors_the_school_owners.test.js` (235), `21_leadership_of_the_directors.test.js` (291): left as is. Each has one `it` of 53 to 76 lines; with the 28-line `require` header it cannot fit under 100 in a file of its own, and splitting inside one `it` would change what a test proves.
- `rules-tests/test/_helpers.js` (277): left as is. It owns the one emulator environment (`env`), its setup and teardown hooks and the seed data every test file imports; splitting it would need the same shared-state rewrite as the worker helpers, and the rules tests cannot be run here.
- `rules-tests/test/*.test.js` that were split: the Firebase emulator is not installed here and cannot be downloaded, so these were checked without running them: `mocha --dry-run` lists the same 690 test titles before and after, every file loads, and ESLint `no-undef` finds no missing names. Running `npm test` in `rules-tests` under the emulator is still required before merging. A test inside a `describe` that relied on state left by an earlier test in that describe would only show up then; the splitter refuses to split inside a `describe` that declares a `let`, but cannot see other dependencies.
- Dart tests left as is: `auth_provider_position_test.dart` (493) and `student_provider_test.dart` (246) have shared fakes of 105 to 200 lines that cannot fit in one helper file; `pending_action_test.dart` (288) and `staff_access_test.dart` (255) each have a `group` too big to fit in one file with its header; `drawer_accordion_test.dart` (103) and `student_directory_test.dart` (294) declare `late` variables in `main` that their `setUp` assigns, which would need a rewrite to share; `circular_view_test.dart` (107) exports `workerJson`, which `circular_lookup_service_test.dart` imports.
- Dart tests that were split: Flutter is not installed here, so they were not run. Checked instead: the list of `group`/`test` titles found in `test/` is identical before and after (846), and the analyzer reports no new message in `test/` apart from the unresolved `package:` imports that every added file repeats. Run `flutter test` before merging and compare the pass count with the base. Private names of the top-level helpers became public (`_sat` is now `sat`, or `hSat` where `sat` was already used) because they moved to `<name>_helpers.dart`; generated files carry `// ignore_for_file: unused_import` because each copies the imports of the original.
(each entry: file, what changed, why it was needed)
