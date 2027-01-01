# Plan: bring every hand-written file under 100 lines

Scope: 332 files over 100 lines on branch `refactor/split-large-files` (main `c3871f3` merged).
Per-file actions are in `files.md`. Excluded: generated files (`*.g.dart`, `firebase_options*`,
`firestore.rules`, lock files).

How this was examined: every Dart app file was parsed (declarations, members, sizes) and the
repositories and services faked by tests were checked. Non-Dart files were mapped by their
top-level declarations. Not every line was read, so each agent reads a file in full before editing
it. If the code disagrees with the plan, stop and report it.

## Rules for all agents
1. Target 100 lines or fewer per file, counting imports. Do not compress code, join lines or delete comments to get there.
2. No behaviour change. No renamed public API. No new dependency. No `dart format` over whole files.
3. Keep every import path working: the original file stays and owns the `part` directives.
4. A part file cannot have imports or its own parts. Add `part` lines to the library root.
5. One agent per folder. One batch per branch, taken from `refactor/split-large-files`. Never push to main.
6. Merge main before each batch. If main changed a file you split, redo the split on main's version.
7. If a file cannot reach 100 safely, leave it and report why.
8. Keep `[skip ci]` on commits unless a CI run is wanted.

## Techniques
| Code | Use for | How | Risk |
|---|---|---|---|
| A | Several top-level declarations, or a large extension | Move whole declarations or members into part files. A large extension becomes several named extensions on the same type. | Low |
| B | A long `build` or widget method | Extract sections into private widgets (preferred) or `List<Widget> _section(context)` helpers. Pass state and callbacks in. Keep keys, widget order, controllers and `dispose` as they are. | Medium |
| B2 | A long non-widget function | Extract named private steps. Keep the order of awaits, the `mounted` checks and try/catch scope. | Medium |
| C | Data models | Keep fields and constructor in the class. Move the body of `fromMap`/`fromFirestore`/`toMap` to private top-level functions in a part; the factory stays as a one-line delegate. Move computed getters to an extension only if every user imports the library without `show`. | Low to medium |
| D | Repositories and services | Keep fields, constructor and faked methods in the class. Move other methods to extensions in part files. Shorten long methods with B2. | Medium |
| E | JavaScript | Move functions to new modules; the original file re-exports them, so importers are unchanged. | Low |
| F | Firestore rules fragments | Cut a fragment at a function or match boundary into ordered files. The joined output must be byte identical. | Low |
| T | Tests | Split by `group` or scenario; move shared setup to a helper file that is not itself run as a test. | Low |
| X | Exception | Leave as is, for the reason given. | - |

## Traps (verified in this repo)
- Extension members are dispatched statically and cannot be called on `dynamic`. A test fake using `implements` cannot override them.
- Faked with `implements` + `noSuchMethod`: keep these in the class. `StudentRepository`: findForSession, findByAdmissionNumber. `StaffRepository`: getStaffById, watchStaffById. `AuthService`: authStateChanges, currentUser, signInWithEmail, signInWithGoogle, signOut, sendPasswordReset. `StudentAccountApi`: status, endSession, close.
- Before moving any other method of those four classes, check no test reaches it through the fake.
- Moving `Circular.isDraft`, `StudentRecord.personKey` or `StudentRecord.isEnrolled` to an extension broke other files. Keep them in the class.
- Inside an extension, `setState` needs `// ignore_for_file: invalid_use_of_protected_member`, and the class's static members must be qualified.
- A static member of one extension is not visible unqualified in another.
- A mixin cannot declare `on` the class that mixes it in. Do not use mixins to split a single class; use A or D.

## Verification
Setup: Dart SDK from
`https://conda.anaconda.org/conda-forge/linux-64/dart-sdk-3.13.7-hfc2019e_0.conda`
(unzip, then unpack `pkg-*.tar.zst`). If analyze crashes looking for a `version` file, write `3.13.7` into it at the SDK root. Zero analyzer messages without Flutter means the analyzer did not run.

| Change | Required checks |
|---|---|
| A (pure move) | `DART=<path> python3 tool/split_check/check.py <base-commit>` prints `RESULT: IDENTICAL` |
| B, B2, C, D | `flutter analyze` (no new findings against base) and `flutter test` (same pass count). check.py is not enough: these are code changes, and without Flutter most types are unresolved. |
| E | `cd worker && npm test` with the same test count; `npx wrangler deploy --dry-run`; exported names unchanged |
| F | `bash tool/build_rules.sh --check`; `sha256sum firestore.rules` unchanged; rules tests |
| T | Same list of test names and same pass count before and after |

Agents without Flutter use the GitHub Android workflow (debug build). Its analyze step does not fail the build, so read the log. Widget changes (B) also need a person to open the screen.

## Order
1. Record the baseline: run the Android debug workflow on the current branch and save the analyze and test results. Fix failures first.
2. F, then E (checkable without Flutter).
3. A.
4. C.
5. D, one repository at a time.
6. B and B2, five screens at a time. Money screens (bursar) and auth last, one at a time.
7. T, once app code is stable. First compare `rules-tests/firestore.rules.test.js` with `rules-tests/test/`: move missing tests, then delete it.

## What the reviewer checks on each batch
Diff touches only planned files; no joined or compressed lines used to get under 100; public names unchanged; checks above re-run independently; for B, widget order, keys, controllers and dispose unchanged; for D, fakes still intercept.

## Sources
- https://dart.dev/language/extension-methods
- https://dart.dev/language/mixins

## Existing repo guard
CI runs `.github/scripts/check-file-size.sh`. Read it before starting and, when this plan is done, consider lowering its limit to 100 (keep the X files exempt).
