# Semester circular: build plan

Written so any model or developer can pick up a phase and build it without the
chat history. Read sections 1 to 4 first, then do one phase at a time.

## 1. What this is

Before each semester the school sends parents, guardians and students a
circular ("Communication from the Accounts Office", one A4 sheet, two pages).
The app has no model for it. This plan adds it.

The circular has six parts. The app already covers some of them:

| Circular part | In the app today |
|---|---|
| 1. Student details and balance from the previous semester | Student name exists. No carried-forward balance. |
| 2. School fees structure: a table of fee lines per class | **Missing.** `student_fees.tuition` is one number; `class_tuition` is one amount per class. |
| 3. Payment guidelines: minimum at start, dated instalments, clear before exams | **Missing.** Status is only Not paid / Balance due / Cleared. |
| 4. Student requirements in kind (gloves, brooms, ...) | **Missing.** Only a free-text `requirements` string on the admission letter. |
| 5. Mode of payment: School Pay code, bank account, no cash at the Bursar's office | **Missing.** `PaymentMethod` still allows cash. Payment details exist only for the application fee. |
| 6. Reporting date and time | **Partly.** `settings/semester` holds one set of dates for all tracks. |

## 2. Decisions already made (do not reopen without asking the user)

1. **Nothing is fixed.** School fees, student requirements, the payment plan and
   reporting dates all change **every semester and for every class**.
   Certificate and diploma differ, and next semester they change again. Never
   hard-code a fee line, a requirement or an amount.
2. One circular per semester. Inside it, one block per class, where a class is
   track + year + semester, the same key as `class_tuition`:
   `${programType.name}_Y${year}S$semester`, for example
   `diplomaExtensionNursing_Y1S2`.
3. **The Bursar owns the circular**: creates, edits and publishes it. It is
   added to the Bursar role.
4. **The Registrar may edit only the dates** (reporting date and time) and can
   read the rest. The Registrar already owns `settings/semester`.
5. Money is whole UGX integers. No decimals anywhere.
6. Published circulars are kept forever, so old semesters still show what the
   school charged and asked for.
7. **One class, one fee.** Tuition and requirements are identical for every
   student of a class in a semester. What a student still owes from before is
   a separate **balance from before** (`circular_balances`), shown on the *next*
   semester's circular. It is never added to the class table or to
   `student_fees.tuition`.
8. **Balances from before** are set by the Bursar with two ticks per student
   (or for everyone at once): "no tuition behind" and "no requirements
   behind". If something is still behind the box stays unticked and the Bursar
   enters the tuition amount and a list of items with a number each
   (typed list, not free text). Editable while the circular is a draft.
9. **Assistants have their senior's powers on the circular** (Bursar's
   assistants: everything the Bursar does; Registrar's assistants: the dates).
   While the senior's Auto-verify is on they write directly
   (`isBursarWriter()` / `isRegistrarWriter()`); while it is off every change
   is queued as a pending action and the senior approves it
   (`VerificationGate`, types `circular.*` in `PendingType`).

10. **A circular is per student, never public.** Each student is given his
    own (`circular_issued/{semester}_{code}`), either a frozen copy of the
    built circular (his class block, dates and balance) or a picture/file the
    Bursar uploaded instead of typing (Word, PDF, photo; typing is easier on
    a desktop than a phone). Giving it needs a published circular.
    Download and print are offered to the student and to the Bursar.
11. **Once given, it is the student's.** It is never deleted and never silently
    changed. Errors are corrected by the Bursar or an assistant (approval when
    Auto-verify is off); each correction appends who, when, why and what it
    said before (`corrections`, at most 10), and the student sees
    "corrected on <date>".

12. **Reminders in the middle of a semester.** The end-of-semester circular is
    given once; during the semester the Bursar sends reminders about what is
    still pending (`circular_reminders/{semester}_{code}_{n}`). Each is worked
    out from the live fee record (class total less paid), the requirements the
    student has not yet brought (`circular_receipts`) and his balance from
    before, and records the figures of that day. Created once, never changed or
    deleted; the next reminder is a new one (at most 30 per student). The
    student sees his own on his circular screen (Worker `POST /circular`
    returns `reminders`). Assistants follow the Auto-verify rule. Registrar and
    tutor notices are separate and academic.
13. **Publishing** sets every student of a class to the one class total
    (answered: keep).

## 3. Repo conventions you must follow

Read these before writing code. Breaking them fails CI or breaks tests.

- **File size.** New source files stay at or under 100 lines where practical
  (the refactor plan in `docs/SPLIT_PLAN.md` targets 100; 150 is the hard
  ceiling for Dart). Split by responsibility early; do not write a big file and
  split it later.
- **Dart structure.** Big classes use `part` files. The owner file holds the
  imports and `part '...';` lines; each part starts with `part of 'owner.dart';`
  and holds an `extension` or helper. Follow `lib/data/repositories/
  fee_repository*.dart` as the pattern.
- **Fakes in tests.** Tests have classes that `implements FeeRepository` and
  override its methods. Dart extension methods **cannot be overridden**, so a
  method that a fake overrides must stay inside the class body. Before moving
  any method to an extension, grep `test/` for `implements <Class>` and
  `@override`.
- **Rules.** `firestore/*.rules` fragments are joined in name order into
  `firestore.rules`. After editing any fragment run `bash tool/build_rules.sh`
  and commit both. CI runs `bash tool/build_rules.sh --check`.
- **Rules helpers** (in `firestore/01*.rules`): `isBursar()` (senior Bursar),
  `isBursarDuty()` (Bursar or assistant), `isBursarWriter()` (Bursar, or an
  assistant whose write is auto-verified), `isRegistrar()`, `isRegistrarDuty()`,
  `isRegistrarWriter()`, `isPrincipalLevel()`, `isFeeStamp()` (checks
  `updatedBy == auth uid` and `updatedAt == request.time`). Reuse them; do not
  invent role checks.
- **Rules tests** live in `rules-tests/test/*.test.js` (mocha, Firestore
  emulator, needs Java). One file per topic, number-prefixed. Run from
  `rules-tests/` with `npm test`.
- **Worker** (`worker/src`) is plain ES modules, one small file per concern,
  tests in `worker/test` (`npm test`, `node --test`). Keep a file under 100
  lines and re-export from the old path if you move code.
- **Commits.** Put `[skip ci]` in the message of working commits. Build and
  release runs are started by hand (see `docs/GITHUB_ACTIONS_SETUP.md`).
- **Branch.** Work on a branch off `main`, never on `main`. Merge only after
  CI passes.
- **No Flutter SDK in many sandboxes.** If `flutter` is missing, use the Dart
  analyzer via `tool/split_check/check.py` for syntax and name errors, and say
  clearly that `flutter analyze` / `flutter test` still have to run in CI.

## 4. Data model (Firestore)

The Registrar must be able to write dates but nothing else. Firestore rules
cannot restrict writes to one nested key inside a map, so **dates live in their
own documents**. Three owners, three places:

```
circulars/{semester}                         Bursar owns
  semester     string  e.g. "2027-01" (YYYY-MM, the month the semester starts)
  title        string
  status       "draft" | "published"
  intro        string          opening wording
  closing      string          closing wording
  payment      map
    schoolPay      bool        pay through School Pay codes
    noCash         bool        cash not accepted at the Bursar's office
    bankName       string      e.g. "Centenary Bank"
    accountName    string
    accountNumber  string
  publishedAt  timestamp?      set once, on publish
  updatedBy, updatedAt         (isFeeStamp)

circulars/{semester}/classes/{classKey}      Bursar owns
  programType  string          one of the six ProgramType names
  year         int             1 to 3
  semester     int             1 or 2
  label        string          printed heading, e.g. "DNE/DME (1:2)"
  lines        list of {name: string, amount: int}     fee lines, in print order
  total        int             sum of lines (computed by the app)
  plan         map
    startMinimum   int         due at the start of the semester
    instalments    list of {amount: int, due: "YYYY-MM-DD"}
    clearBy        string      free text, e.g. "before examinations"
  requirements list of {id: string, name: string, quantity: string}
  updatedBy, updatedAt

circulars/{semester}/dates/{classKey}        Registrar owns
  reportingDate  string "YYYY-MM-DD"
  reportingTime  string "HH:mm"       e.g. "17:00" (reporting is "before 5pm")
  note           string?             e.g. "two weeks psychiatric experience at Butabika"
  updatedBy, updatedAt

circular_balances/{semester}_{paymentNumber}   Bursar and assistants; semester is
                                      the circular it appears on
  semester, paymentNumber
  tuitionClear         bool           ticked "no tuition behind"
  tuitionBehind        int            0 when ticked, else whole UGX owed (> 0)
  requirementsClear    bool           ticked "no requirements behind"
  requirementsBehind   list           [] when ticked, else 1 to 40 of {name, quantity >= 1}
  updatedBy, updatedAt

circular_receipts/{semester}_{paymentNumber}   Bursar owns (phase 5, optional)
  items   map of requirementId -> bool    received or not
```

Notes:

- `classKey` equals the `class_tuition` id, so publishing can reuse that path.
- A class with no `dates` document simply has no reporting date yet.
- Rules cannot loop over a list, so they cannot check every fee line or verify
  that `total` equals the sum. Check shape and size in rules (`lines` is a list,
  `lines.size() <= 30`, `requirements.size() <= 40`, `instalments.size() <= 6`)
  and validate each element in the app. Only the senior Bursar can write, which
  is why this is acceptable. Say so in the rules comment.

### Example: the 2026 circular as test data

Use this as a fixture in tests. Mapping (confirmed by the user): the diploma
has four programs, two direct and two extension, for nursing and for midwifery.
"DND" and the other direct classes = `diplomaDirectNursing` and
`diplomaDirectMidwifery`; DNE/DME = `diplomaExtensionNursing` and
`diplomaExtensionMidwifery`; "(3:2)" = year 3, semester 2.

| Line | DND 3:2 | DNE/DME 2:1 | DND 2:2 | DNE/DME 1:2 | DND 1:2 |
|---|---|---|---|---|---|
| Tuition | 1,000,000 | 1,000,000 | 1,000,000 | 1,000,000 | 1,000,000 |
| Clinicals / Domiciliary | 280,000 | 280,000 | 280,000 | 280,000 | 280,000 |
| Medical | 25,000 | 25,000 | 25,000 | 25,000 | 25,000 |
| Resource Centre | 50,000 | 50,000 | 50,000 | 50,000 | 50,000 |
| Guild | 5,000 | 5,000 | 5,000 | 5,000 | 5,000 |
| Sports | 10,000 | 10,000 | 10,000 | 10,000 | 10,000 |
| Examination (External) | 230,000 | 230,000 | 230,000 | 230,000 | 230,000 |
| Examination (Internal) | 150,000 | 150,000 | 150,000 | 150,000 | 150,000 |
| JIK | 5,000 | 5,000 | 5,000 | 5,000 | 5,000 |
| Research | 125,000 | 125,000 | none | 125,000 | none |
| Psychiatric | none | none | none | 250,000 | none |
| Dedication | 50,000 | 50,000 | none | none | none |
| Graduation | 150,000 | 150,000 | none | none | none |
| **Total** | **2,080,000** | **2,080,000** | **1,755,000** | **2,130,000** | **1,755,000** |

Payment plan: DNE/DME (1:2) pays 1,250,000 at the start; every other class pays
at least 1,000,000. Everyone then pays 500,000 before March 2027 and clears the
rest before examinations. Reporting: DNE/DME on 2027-01-15 (two weeks of
psychiatric experience at Butabika); other diplomas on 2027-01-24; both before
17:00. Requirements for that semester (all diploma classes): surgical gloves 2
boxes, disposable gloves 4 boxes, surgical masks 1 box, sanitizer 1 bottle,
toilet paper 1 carton, outside brooms 2, inside brooms 2, Vim 1 bottle.
**This is one semester's data. The next semester's values will differ.**

## 5. Firestore rules

Four fragments (the fourth is `07_fees_7_circular_balances.rules`), sorted right after the other fee fragments (each under 100
lines): `07_fees_4_circulars.rules` (helpers and the parent document),
`07_fees_5_circular_classes.rules` and `07_fees_6_circular_dates.rules` (dates
and receipts). Class blocks and dates are top-level full-path matches
(`match /circulars/{circularId}/classes/{classKey}`), so each fragment stays a
complete `match` block. Then `bash tool/build_rules.sh`.

Access:

| Path | Read | Create / update | Delete |
|---|---|---|---|
| `circulars/{s}` | `isBursarDuty() \|\| isRegistrarDuty() \|\| isPrincipalLevel()` | `isBursarWriter()`, only while `resource.data.status == 'draft'` (or create), stamped with `isFeeStamp()`; `status` may change draft to published once, never back | never |
| `circulars/{s}/classes/{k}` | same | `isBursarWriter()`, only while the parent is a draft: `get(/databases/$(database)/documents/circulars/$(s)).data.status == 'draft'` | draft only |
| `circulars/{s}/dates/{k}` | same | `isRegistrarWriter()`; allowed even after publish (dates move), with `hasOnly(['reportingDate','reportingTime','note','updatedBy','updatedAt'])` and `isFeeStamp()`-style stamp | never |
| `circular_balances/{s}_{code}` | `isBursarDuty()` | `isBursarWriter()`, only while circular `s` is a draft | draft only |
| `circular_receipts/{id}` | `isBursarDuty()` | `isBursarWriter()` | never |

Also check in rules: `classKey` equals `programType + '_Y' + year + 'S' + semester`
(copy the check from `class_tuition`), `programType` is one of the six names,
dates match `[0-9]{4}-[0-9]{2}-[0-9]{2}`, times match `[0-2][0-9]:[0-5][0-9]`,
all amounts are ints between 0 and a sane maximum.

Rules tests (`rules-tests/test/31_circulars_parent`, `_classes`, `_dates` and
`_receipts` `.test.js`, with shared data in `_circular_fixtures.js`): Bursar can create and edit a draft;
Bursar cannot edit after publish; Bursar cannot unpublish; Registrar can write
dates, also after publish; Registrar cannot write a class block, a fee line or
the parent; a Bursar assistant may write while Auto-verify is on and is refused while it is off;
Principal and Registrar can read; a student or signed-out user cannot; a bad
`classKey`, a negative amount and an unknown field are refused.

## 6. App code (Flutter)

Models (`lib/data/models/`, one small file each, `fromMap`/`toMap`, no Firebase
imports in plain value types):

- `fee_line.dart`: `FeeLine {name, amount}`.
- `circular_plan.dart`: `CircularPlan {startMinimum, instalments, clearBy}` and
  `Instalment {amount, due}`.
- `circular_requirement.dart`: `CircularRequirement {id, name, quantity}`.
- `circular_class.dart`: `CircularClass` with `classKey`, the fields above, and
  `int get total => lines.fold(0, (s, l) => s + l.amount)`. The saved `total` must
  equal this getter; tests assert it.
- `circular.dart`: `Circular` (parent fields and `payment`) and `CircularDates`.

Repository (`lib/data/repositories/circular_repository.dart` plus `part` files,
same shape as `FeeRepository`: injectable `FirebaseFirestore`/`FirebaseAuth`,
private `_stamp()` adding `updatedBy`/`updatedAt`):

- `watchCircular(semester)`, `watchClasses(semester)`, `watchDates(semester)`.
- `saveDraft(circular)`, `saveClass(semester, circularClass)`, `deleteClass`.
- `copyFromSemester(from, to, {Set<String>? classKeys})`: copies the parent and
  the chosen class blocks into a new draft. Does **not** copy dates (they change
  every semester and belong to the Registrar).
- `copyClass(semester, fromKey, toKey)`: fills one class block from another in
  the same circular; the caller edits the differences.
- `publish(semester)`: see below.
- `saveDates(semester, classKey, dates)`: Registrar only.
- Keep methods that fakes will override inside the class body.

**Publish.** One Bursar action, in this order: (1) validate every class block
(at least one line, every total equals the line sum); (2) for each class call the
existing `saveClassTuition(programType, year, semester, total)` and
`setClassTuition(records, total)` so student tuition becomes that class's total;
(3) set `status: 'published'` and `publishedAt`. If step 2 fails part way, leave
the circular as a draft and show which classes were applied. **Confirm with the
user that `tuition` should become the whole grand total** (it is the number the
balance is computed from). Do not touch `paid`.

Screens (each file under 100 lines, widgets in separate files):

- `lib/screens/bursar/circular/`: `circular_list_screen.dart` (semesters, draft
  or published, "New from last semester"), `circular_editor_screen.dart`
  (shared wording and payment details, list of class blocks),
  `circular_class_editor.dart` (fee lines with a live total, plan, requirements,
  "copy from another class"), and small widgets for a line row, an instalment
  row and a requirement row. Published circulars open read-only.
- `lib/screens/registrar/circular_dates/`: one screen listing the classes of the
  chosen semester with a date picker and a time field each. Read-only view of
  the rest is optional.
- Routes: add to `lib/core/router/app_routes.dart` (`bursarCirculars =
  '/bursar/circulars'`, `registrarCircularDates =
  '/registrar/circular-dates'`), register in
  `lib/core/router/routes/bursar_routes.dart` and the Registrar routes file, and
  add the access rule in `lib/core/router/route_access.dart` (follow
  `bursarSeniorOnly`; the circular editor is **senior Bursar only**).
- **Balances from before** screen (phase 3): for the draft of semester S, a
  list of students with the two tick boxes, a "tick all: nothing behind" button
  (`saveBalances`), and per-student entry of the amount and item list for those
  left unticked. The previous semester's `balance` can prefill the amount.
- Every circular write goes through `VerificationGate`; an assistant sees "sent
  to the Bursar for approval" (`SentForApproval`). `PendingActionExecutor`
  re-runs the same repository method as the senior
  (`pending_action_executor_apply_circular.dart`).
- Add an entry from the Bursar dashboard and the Registrar's menu.
- DONE (branch `circular-payment-methods`): the payment dialog offers only Bank, School Pay and Correction. `PaymentMethod.mobileMoney` and `.cash` stay in the enum so old records parse. Original note: remove cash from the choices in `lib/screens/bursar/detail/payment_dialog.dart`
  when the published circular for the current semester has `noCash: true`; keep
  `PaymentMethod.cash` in the enum so old records still parse.

## 7. What students and parents see

Parents use a payment code and no account, like `POST /fees`. So the circular is
served by the Worker, not read directly:

- New Worker route `POST /circular` (own file, for example
  `worker/src/circular.js`, route group registered next to `/fees` in
  `worker/src/index.js`): input is the payment code and the same guardian check
  as `/fees`; it finds the student's class, reads the **published** circular for
  the upcoming semester, and returns the shared wording, the payment details, that
  class's fee lines, plan, requirements and dates, plus **that student's own
  balance from before** (`circular_balances`). It never returns other
  classes or other students' balances.
- Worker tests in `worker/test/circular.test.js`: published circular returned;
  draft never returned; another class never returned; unknown code refused;
  guardian check enforced.
- Flutter: a "This semester's circular" screen reached from the fee view, using
  a new `CircularView` model, like `fee_view.dart`.
- Optional: render the circular as a PDF with the existing PDF code
  (`lib/core/utils/*pdf*`), laid out like the paper circular.

## 8. Phases (do them in order, one branch and one merge per phase)

**Status (phase 7, branch `circular-phase7-reminders`):** mid-semester reminders: rules fragment `07_fees_9_circular_reminders.rules`, `CircularReminder`, `watchReminders`/`sendReminders` with the approval gate, Worker returns the student's own reminders, the student's circular screen lists them, the Bursar's "Payment reminders" screen sends to one or all who still owe. Not yet: a PDF for a reminder. Not run here: `flutter analyze`, `flutter test`, the rules emulator (CI).

**Earlier status (phase 6, branch `circular-phase6-issue-upload`):** done. 6a: the issued record (rules `07_fees_8_circular_issued.rules`, `CircularIssue`, `issue`/`correct`/`watchIssued`, approval gate). 6b: Worker `PUT/GET /files/circulars/{semester}/{code}/{name}` (Bursar and assistants write, Principal and Deputy read, never overwritten), `POST /circular` returns only the student's own issued copy (404 until given; shows when and why corrected, never the old text), `POST /circular/file` streams his own uploaded file; Flutter: the student's circular screen has Download and Print (built copy as a PDF, or the uploaded file), the Bursar's "Give circulars" screen (per student: give, upload a picture or file, correct with a logged reason, open or print, give to all). Not run here: `flutter analyze`, `flutter test`, the rules emulator (CI).

**Earlier status:** phase 1 is written on branch `circular-phase1-rules`; its emulator
tests still have to run in CI. Phase 2b (`circular-phase2b-balances-assistants`)
adds balances from before, assistants' powers and the approval gate. Phase 3 is written on `circular-phase3-bursar` (branched from phase 2b): the Bursar's circular list, editor, class editor and balances screen with "tick all" (`lib/screens/bursar/circular/`), routes and a drawer entry for the Bursar and assistants. Not yet done from section 6: removing cash from `payment_dialog.dart`. The circular can be downloaded as a PDF (`lib/core/utils/circular_pdf*.dart`, `circularPdf(...)`): per class or all classes from the editor; it can also print one student's balance from before, which phase 5 will use. Phase 4 is written on `circular-phase4-dates` (branched from the PDF branch): the Registrar's "Circular dates" screen (`lib/screens/registrar/circular_dates/`), at `/registrar/circular-dates`, open to the Registrar and assistants, with a menu entry. It works on published circulars too. Not run on a device yet. The screens have not run on a device; `flutter analyze` and `flutter test` still have to run in CI. Phase 2 is written on `circular-phase2-models`
(branched from phase 1): models, repository and 25 plain Dart tests. The Dart
tests ran here with a stand-in for `flutter_test`; `flutter analyze` and
`flutter test` still have to run in CI.
Phase 5 (`circular-phase5-student`, branched from phase 4) adds `POST /circular` to the Worker and a "Semester circular" button on the student and parent fees screen. The Worker route reuses the fee check (`worker/src/fees_identity.js`, now shared with `/fees`), shares its daily lookup quota, shows the newest published circular, and returns only the student's own class block (the class they move up to, else their current class), their reporting date and their own balance from before. Worker tests pass; the Dart tests and screens still have to run in CI.

1. **Rules and tests.** Fragment, `build_rules.sh`, rules tests. Done when
   `npm test` in `rules-tests/` passes and `build_rules.sh --check` is clean.
2. **Models and repository.** Plain Dart tests for totals, `fromMap`/`toMap`,
   copy methods and publish validation, using the fake-Firestore approach the
   existing repository tests use. Done when `flutter test` passes (or the
   analyzer shows no new errors when Flutter is unavailable, stated plainly).
3. **Bursar editor.** Screens, routes, access rule, dashboard entry.
4. **Registrar dates screen.** Same pattern, dates only.
5. **Student view.** Worker route and tests, then the Flutter screen.
6. **Optional:** requirement receipts (`circular_receipts`), PDF output. Receipts are built on `circular-phase6-issue-upload`: `CircularReceipt` model, `CircularRepository.watchReceipts/saveReceipt` (after publishing; an assistant's save waits for the senior through `PendingType.circularReceipts`), and the Bursar's "Requirements received" screen (`lib/screens/bursar/circular/circular_receipts_screen.dart`, route `/bursar/circulars/receipts`). A student's class is the one he moves up to, else his own (`circularKeysFor`). Tests: `test/circular_receipts_test.dart`. Not run on a device or in CI yet.

## 9. Open questions to ask the user before the phase that needs them

- Confirm the track mapping in section 4 (DND, DNE/DME).
- Answered: publishing sets each student to the one class total.
- Answered: Bursar assistants edit, through approval while Auto-verify is off.
- Answered: a balance from before is a typed list of items with numbers, plus a
  tuition amount, never added to the class fee.
- Should a published circular still be editable by the Bursar (a correction
  notice), or locked for good?

## 10. Checks before every push

```
bash tool/build_rules.sh --check
(cd worker && npm test)
(cd rules-tests && npm test)        # needs Java for the emulator
DART=<path to dart> python3 tool/split_check/check.py main   # analyzer delta vs main
find lib -name '*.dart' | xargs wc -l | awk '$1>150 && $2!="total"'   # expect no output
```

Then push the branch and start the Windows and Android workflows by hand.

**Bursar chooses the class per student (branch `circular-bursar-picks-class`, from main):** on "Give circulars" each student has a "Choose the class" menu entry. The class shown is the Bursar's choice, else the class already given, else the usual one (the class he moves up to). Give, upload, give-all and correct all use it, and the class is stored on the student's circular as before, so no rules or Worker change. A student already given a circular keeps it until the Bursar corrects it. Not run here: `flutter analyze`, `flutter test`.
