# File-split plan (no behaviour change)

Goal: every source file well under 300 lines, ideally in the 100s, and under 100 wherever a pure move allows it. Nothing in this plan changes logic: code is moved, never rewritten.

## What I found

- 233 Dart files in `lib/` are over 100 lines (14 over 300).
- 38 JS files (worker src, worker tests, rules tests) and 13 rules fragments are over 100 lines.
- The project already splits files with Dart `part` / `part of` and `export`, so the same convention is used here.

| Category | Meaning | Dart files |
|---|---|---|
| A | A pure move reaches 100 lines or fewer per file | 156 |
| B | A pure move leaves the main file at 101-150 (fields, constructors and `@override` methods must stay in the class) | 33 |
| C | One single method/function is longer than ~90 lines, so moving whole members cannot go below its size | 44 |

Category C is where a pure move stops working: one method or function is longer than a whole file should be. You gave permission to cut those into helper functions or widgets. The cuts keep the same code and the same behaviour; only the boundaries change (a body becomes calls to named helpers). Stage 6 below says how each one is cut.

File size is not a goal in itself: where a file is clearer as five 20-line files than one 90-line file, it is split that way. The 90-line figure is a ceiling for a part, not a target.

## How each split is done safely

- **Dart class too big:** fields, constructors and `@override` methods (`build`, `initState`, `dispose`) stay in the main file. Every other method moves into a `part of` file as `extension _Name on _State` (private, same library, so private fields stay reachable). Each part holds about 90 lines.
- **Dart file of many top-level items:** each group moves to a `part of` file, so imports and private names do not change.
- **Dart file that is already a `part of`:** the owner file gets the extra `part` lines; new parts never carry their own imports.
- **JS:** new modules are re-exported from the original path (`export * from './x.js'`) so no importer changes. Test helpers go in `test/_helpers.js`, which does not match `*.test.js`, so `node --test test/*.test.js` still runs only tests.
- **Rules fragments:** `firestore.rules` is the byte-for-byte concatenation of `firestore/*.rules` in name order. A split is correct exactly when `bash tool/build_rules.sh --check` still passes. New fragment names must sort between their neighbours (e.g. `01b` becomes `01b1`, `01b2`).
- **rules-tests:** `package.json` runs one file, so the test script gains a glob. That is a config edit, not a logic change.

## Order of work

1. Rules fragments: safest, proven byte-identical by the existing `--check`.
2. worker/src: JS modules with re-exports; `npm test` in `worker/`.
3. Dart category A, one folder at a time, with `flutter analyze` + `flutter test` after each folder.
4. Dart category B.
5. Tests (`test/`, `worker/test`, `rules-tests`).
6. Category C (long methods cut into helpers; permission given).

7. Left alone: generated files (see the last section).

Per-stage proof: line count of every touched file, analyzer clean, tests pass, and a check that the set of code lines before and after is identical apart from the added `part` / `extension` wrapper lines. After the last stage, `.github/scripts/check-file-size.sh` can be lowered from 300 and made to fail instead of warn.

> Reading the ranges: a part's range runs from its first to its last member. Fields, constructors and `@override` methods that sit between them stay in the main file, so a range is not one contiguous block.

> Not run yet: the Flutter SDK is not available here, so `flutter analyze` and `flutter test` must run on your side (or in CI) at each stage. This plan comes from reading file structure, not from compiling.

## Stage 1: Rules fragments (13)

- `firestore/01_helpers.rules` 292 lines -> 3 fragments
  - part 1: L8-113 (function isActiveStaffRecord, function isStaff, function isStaffRole, function isDirector +15 more)
  - part 2: L115-201 (function studentDetailsOk, function personLinkOk, function personUnchanged, function reentryOk)
  - part 3: L203-290 (function closesForReentry, function intakeAdmitting, function studentStatusAllowed, function isStaffDetailsEdit +3 more)
- `firestore/01b_helpers_accounts.rules` 303 lines -> 4 fragments
  - part 1: L1-93 (function setupDone, function registrationOpen, function isFirstDirectorCreate, function isLeadingDirectorCreate +2 more)
  - part 2: L95-181 (function isPrincipalTermination, function isDeputyTermination, function isDirectorStaffSuspension, function isBossSuspension +1 more)
  - part 3: L183-281 (function isStaffReinstatementByLeader, function isActiveTutor, function isAssignedToSubject, function assignmentTopics +8 more)
  - part 4: L283-301 (function numberReservedFor, function isFeeStamp, function paymentPath)
- `firestore/01d_helpers_leadership.rules` 144 lines -> 2 fragments
  - part 1: L5-104 (function staffPath, function isActiveDirectorRec, function isLeaderRec, function leadershipStamp +5 more)
  - part 2: L106-142 (function isDirectorRemoval, function isDirectorReinstatement)
- `firestore/02_staff.rules` 142 lines -> 2 fragments (one block is 113 lines; cannot go lower without cutting it)
  - part 1: L12-124 (match /staff/)
  - part 2: L126-140 (match /staff_positions/)
- `firestore/02a_staff_applications.rules` 148 lines -> 2 fragments
  - part 1: L9-87 (match /staff_applications/)
  - part 2: L89-147 (function isApplicationDetails, function isApplicationApproval)
- `firestore/03_public_posts.rules` 164 lines -> 1 fragments (one block is 157 lines; cannot go lower without cutting it)
  - part 1: L6-162 (match /public_posts/)
- `firestore/05_people.rules` 238 lines -> 4 fragments
  - part 1: L3-89 (match /admins/, match /tutors/)
  - part 2: L91-135 (match /tutor_assignments/)
  - part 3: L137-215 (match /students/)
  - part 4: L217-236 (match /student_numbers/)
- `firestore/06_content.rules` 143 lines -> 2 fragments (one block is 112 lines; cannot go lower without cutting it)
  - part 1: L3-28 (match /subjects/)
  - part 2: L30-141 (match /content_items/)
- `firestore/07_fees.rules` 145 lines -> 3 fragments
  - part 1: L4-41 (match /fee_numbers/, match /class_tuition/)
  - part 2: L43-131 (match /student_fees/)
  - part 3: L133-143 (match /fee_guardians/)
- `firestore/08_academic.rules` 186 lines -> 2 fragments
  - part 1: L1-91 (match /student_bio/, match /coursework/, match /student_results/, match /uhpab_results/ +1 more)
  - part 2: L93-184 (match /discipline_cases/, match /student_discipline/, match /student_placements/, match /student_attendance/ +2 more)
- `firestore/08f_uhpab_attempts.rules` 209 lines -> 3 fragments (one block is 96 lines; cannot go lower without cutting it)
  - part 1: L1-96 (match /uhpab_attempts/)
  - part 2: L98-168 (match /uhpab_registration/, match /lifecycle_log/)
  - part 3: L170-207 (match /uhpab_publishes/)
- `firestore/08i_principal_actions.rules` 112 lines -> 2 fragments
  - part 1: L5-40 (match /director_roster/)
  - part 2: L42-110 (match /principal_terminations/)
- `firestore/08l_signed_documents.rules` 232 lines -> 1 fragments (one block is 230 lines; cannot go lower without cutting it)
  - part 1: L1-230 (match /signed_documents/)

## Stage 2 and 5: JS (worker/src, worker/test, rules-tests)

| File | Lines | Units | Longest unit | Verdict |
|---|---|---|---|---|
| `rules-tests/firestore.rules.test.js` | 6204 | 100 | 274 | longest unit 274 lines; ~284 at best without editing it |
| `worker/test/admissions.test.js` | 755 | 21 | 152 | longest unit 152 lines; ~162 at best without editing it |
| `worker/src/index.js` | 411 | 9 | 233 | longest unit 233 lines; ~243 at best without editing it |
| `worker/src/admissions.js` | 390 | 20 | 106 | longest unit 106 lines; ~116 at best without editing it |
| `worker/test/student_account.test.js` | 390 | 21 | 68 | split by unit |
| `worker/src/student_account.js` | 379 | 34 | 42 | split by unit |
| `worker/test/student_bearer.test.js` | 355 | 32 | 62 | split by unit |
| `worker/test/devices.test.js` | 317 | 16 | 112 | longest unit 112 lines; ~122 at best without editing it |
| `worker/test/recovery.test.js` | 315 | 12 | 132 | longest unit 132 lines; ~142 at best without editing it |
| `worker/test/rollover.test.js` | 304 | 10 | 154 | longest unit 154 lines; ~164 at best without editing it |
| `worker/test/account_lock.test.js` | 283 | 19 | 93 | longest unit 93 lines; ~103 at best without editing it |
| `worker/src/admissions_payment.js` | 246 | 16 | 50 | split by unit |
| `worker/src/admissions_decision.js` | 244 | 18 | 36 | split by unit |
| `worker/src/service_account.js` | 241 | 20 | 43 | split by unit |
| `worker/test/worker.test.js` | 235 | 25 | 35 | split by unit |
| `worker/src/director_events.js` | 219 | 9 | 96 | longest unit 96 lines; ~106 at best without editing it |
| `worker/src/rollover.js` | 219 | 14 | 52 | split by unit |
| `worker/test/director_events.test.js` | 216 | 7 | 84 | split by unit |
| `worker/test/uhpab.test.js` | 203 | 21 | 82 | split by unit |
| `worker/src/notifications.js` | 200 | 13 | 70 | split by unit |
| `worker/src/student_recovery.js` | 197 | 12 | 31 | split by unit |
| `worker/test/trash.test.js` | 196 | 5 | 122 | longest unit 122 lines; ~132 at best without editing it |
| `worker/src/recovery.js` | 195 | 15 | 37 | split by unit |
| `worker/test/notifications.test.js` | 187 | 6 | 85 | split by unit |
| `worker/test/student_claim_requests.test.js` | 176 | 9 | 106 | longest unit 106 lines; ~116 at best without editing it |
| `worker/src/student_claim_requests.js` | 173 | 8 | 50 | split by unit |
| `worker/src/fees.js` | 164 | 10 | 71 | split by unit |
| `worker/src/admissions_files.js` | 152 | 20 | 37 | split by unit |
| `worker/src/uhpab.js` | 152 | 10 | 35 | split by unit |
| `worker/src/approval_events.js` | 142 | 9 | 71 | split by unit |
| `worker/src/questions.js` | 141 | 8 | 49 | split by unit |
| `worker/src/account_kind.js` | 138 | 13 | 42 | split by unit |
| `worker/test/fees.test.js` | 136 | 17 | 49 | split by unit |
| `worker/src/trash.js` | 128 | 14 | 36 | split by unit |
| `worker/test/questions.test.js` | 111 | 7 | 52 | split by unit |
| `worker/src/device_common.js` | 106 | 15 | 18 | split by unit |
| `worker/src/admissions_form.js` | 104 | 12 | 24 | split by unit |
| `worker/test/public.test.js` | 103 | 12 | 32 | split by unit |

`rules-tests/firestore.rules.test.js` (6,204 lines, 82 `describe` blocks, shared helpers on lines 37-220) becomes `rules-tests/_helpers.js` plus one `*.test.js` per group of related `describe` blocks (~65 files). Mocha's `before` setup moves into the helpers module.

## Stage 3: Dart category A (156 files)

### `lib/screens/public/admission/application_status_screen.dart`: 391 lines
Main file after split: ~98 lines; 4 new part file(s).
- part 1: L22-112 (ApplicationStatusScreen, _fillReference, _run, _check +1 more)
- part 2: L114-202 (_sendPayment, _notifyMe, _downloadReceipt)
- part 3: L204-267 (_applicationPdf, _pdfWithPhoto, _copyButtons)
- part 4: L269-359 (_decision, _result)

### `lib/data/services/admission_api.dart`: 347 lines
Main file after split: ~61 lines; 4 new part file(s).
- part 1: L12-129 (AdmissionFailure, AdmissionDraft, _currentIdToken, close +11 more)
- part 2: L131-220 (applications, files, fileBytes, myPhoto +4 more)
- part 3: L222-305 (offerTemplate, saveOfferTemplate, registerDevice, payments +3 more)
- part 4: L307-345 (_send)

### `lib/data/services/student_account_api.dart`: 342 lines
Main file after split: ~53 lines; 4 new part file(s).
- part 1: L10-113 (StudentAccountFailure, StudentAccountStatus, PendingClaim, ClaimPreview +4 more)
- part 2: L115-212 (requestVerification, requestState, waitingRequests, decideRequest +6 more)
- part 3: L214-293 (sendStudentNotice, pendingClaims, decideClaim, unlink +5 more)
- part 4: L295-340 (_send)

### `lib/screens/director/director_staff_screen.dart`: 336 lines
Main file after split: ~88 lines; 4 new part file(s).
- part 1: L23-119 (DirectorStaffScreen, _snack, _run, _toggleStaff +3 more)
- part 2: L121-169 (_terminateTutor, _reinstateTutor, _trailing)
- part 3: L171-235 (_staffList)
- part 4: L237-292 (_tutorList)

### `lib/data/models/admission.dart`: 329 lines
Main file after split: ~83 lines; 3 new part file(s).
- part 1: L8-96 (kCoreSubjects, kGrades, kApplicantMinAge, kApplicantMaxAge +9 more)
- part 2: L98-260 (PaymentClaim, methodLabel, AdmissionReceipt, InterviewOutcome +2 more)
- part 3: L263-328 (stageLabel, AdmissionFile, AdmissionRecord)

### `lib/data/repositories/account_exit_repository.dart`: 306 lines
Main file after split: ~41 lines; 4 new part file(s).
- part 1: L14-115 (_firestore, _staff, _tutors, _content +8 more)
- part 2: L117-201 (resign, holdFiles, _holdFiles, reinstateTutor +1 more)
- part 3: L203-291 (loadDepartedWork, clearTutor, watchHeldFiles, handOver)
- part 4: L293-304 (_run)

### `lib/widgets/device/device_access_flow.dart`: 294 lines
Main file after split: ~36 lines; 4 new part file(s).
- part 1: L12-110 (DeviceGate, decideGate, _rememberKey, runOnce +1 more)
- part 2: L112-190 (_ensureCode, _ensureDevice, askRemember, rememberThisDevice)
- part 3: L192-249 (showCodeDialog, grouped)
- part 4: L251-292 (askForCode, messageFor)

### `lib/data/repositories/staff_repository.dart`: 282 lines
Main file after split: ~50 lines; 3 new part file(s).
- part 1: L32-114 (_staff, getStaffById, watchStaffById, updateOwnPhone +2 more)
- part 2: L116-210 (signers, watchAssistants, watchDirectorsAndPrincipal, updateOwnName +2 more)
- part 3: L212-280 (updateDetails, _mapWriteError, _read)

### `lib/data/models/reentry.dart`: 281 lines
Main file after split: ~46 lines; 4 new part file(s).
- part 1: L6-124 (ReentryKind, MovementKind, leaving, toMap)
- part 2: L126-156 (fromMap, historyLine, summary)
- part 3: L159-241 (ReentryRules, ReentryState)
- part 4: L243-280 (ReentryStatus)

### `lib/screens/registrar/reentry/reentry_sheet_screen.dart`: 269 lines
Main file after split: ~98 lines; 2 new part file(s).
- part 1: L19-149 (ReentrySheetScreen, _s, _load, _scheduleClassSuggestion +2 more)
- part 2: L151-267 (_submit, _onIntakeChanged, _onYearChanged, _onSemesterChanged)

### `lib/data/repositories/uhpab_publish_repository.dart`: 261 lines
Main file after split: ~47 lines; 3 new part file(s).
- part 1: L35-115 (_record, _sittings, _results, isRecorded +2 more)
- part 2: L117-182 (publish)
- part 3: L184-259 (_publishStudent, _publishMark)

### `lib/data/repositories/discipline_report_repository.dart`: 253 lines
Main file after split: ~37 lines; 3 new part file(s).
- part 1: L20-112 (_firestore, _reports, _uid, _watch +4 more)
- part 2: L114-163 (verifyById, ignoreById, _decideById)
- part 3: L165-251 (_stageVerify, _stageIgnore, _commit)

### `lib/data/repositories/structure_repository.dart`: 248 lines
Main file after split: ~34 lines; 3 new part file(s).
- part 1: L20-100 (_subjects, createSubject, watchSubjectsForTrack, subjectsFor +1 more)
- part 2: L102-172 (getSubjectsByIds, getSubjectById, addStandardSubjects, renameSubject)
- part 3: L174-246 (setTopics, deleteSubject)

### `lib/data/repositories/uhpab_attempt_repository.dart`: 248 lines
Main file after split: ~39 lines; 3 new part file(s).
- part 1: L24-85 (_sittings, _registrations, _results, watchStored +2 more)
- part 2: L87-177 (recordSitting, correctSitting)
- part 3: L179-246 (({, _write)

### `lib/data/models/signed_document.dart`: 245 lines
Main file after split: ~79 lines; 3 new part file(s).
- part 1: L5-39 (SignedDocumentStatus, SignatureType)
- part 2: L41-98 (DocumentSignature)
- part 3: L100-243 (DocumentStamp, signedBy, isFullySigned, isReleased)

### `lib/data/models/publish_rules.dart`: 244 lines
Main file after split: ~12 lines; 4 new part file(s).
- part 1: L8-54 (kPushbackPapers, PublishChange, PublishStudent)
- part 2: L56-111 (PublishOutcome)
- part 3: L113-203 (evaluatePublish)
- part 4: L205-243 (PublishPlan)

### `lib/data/repositories/tutor_repository.dart`: 239 lines
Main file after split: ~43 lines; 3 new part file(s).
- part 1: L24-119 (_tutors, _assignments, registerTutor, createPendingTutor +4 more)
- part 2: L121-204 (assignTutorToSubject, tutorIdsFor, tutorIdsCovering, removeAssignment +2 more)
- part 3: L206-237 (updateTutorStatus, selfTerminate)

### `lib/data/repositories/public_post_repository.dart`: 238 lines
Main file after split: ~46 lines; 3 new part file(s).
- part 1: L14-91 (PostFile, _posts, fetchPublished, fetchUpcomingEvents +3 more)
- part 2: L93-175 (create, _clip)
- part 3: L177-236 (publishPending, moderate, withdraw, _mapError)

### `lib/screens/registrar/signed/signed_document_actions.dart`: 235 lines
Main file after split: ~10 lines; 3 new part file(s).
- part 1: L6-86 (_run, _confirm, _tell, _sign)
- part 2: L88-166 (_return, _addSigner, _removeSigner)
- part 3: L168-233 (_edit, _release, _delete, _savePdf)

### `lib/data/repositories/student_repository.dart`: 224 lines
Main file after split: ~35 lines; 3 new part file(s).
- part 1: L21-103 (_students, _numbers, numberRef, createStudentRecord)
- part 2: L105-181 (getById, findByStudentNumber, numbersWithPrefix, inSet +1 more)
- part 3: L183-222 (updateStudentStatus, watchAllStudents)

### `lib/data/repositories/trash_repository.dart`: 224 lines
Main file after split: ~45 lines; 3 new part file(s).
- part 1: L28-83 (_trash, _semester, _uid, watchAll +2 more)
- part 2: L85-160 (moveToTrash, restore)
- part 3: L162-222 (restoreAll, empty, watchSemester, setSemesterEnd +2 more)

### `lib/screens/public/admission/admission_form_data.dart`: 223 lines
Main file after split: ~50 lines; 3 new part file(s).
- part 1: L9-120 (PickedDocument, _controllers, dispose, payment +2 more)
- part 2: L122-178 (pdfRows, _saved, hasContent, toDraft)
- part 3: L180-221 (restoreDraft)

### `lib/data/services/auth_service.dart`: 219 lines
Main file after split: ~38 lines; 3 new part file(s).
- part 1: L18-109 (_google, googleSupported, currentUser, authStateChanges +6 more)
- part 2: L111-197 (sendEmailVerification, refreshEmailVerified, signedInWithPassword, reauthenticate +2 more)
- part 3: L199-217 (_mapFirebaseAuthException)

### `lib/screens/registrar/trash/trash_screen.dart`: 219 lines
Main file after split: ~62 lines; 2 new part file(s).
- part 1: L12-93 (TrashScreen, _shown, _chosen, _confirm +3 more)
- part 2: L128-217 (_list)

### `lib/data/repositories/principal_action_repository.dart`: 215 lines
Main file after split: ~39 lines; 3 new part file(s).
- part 1: L24-118 (_staff, _proposals, _roster, _uid +6 more)
- part 2: L120-198 (execute, _secondaryApp, _randomPassword)
- part 3: L200-213 (_guard)

### `lib/data/repositories/staff_application_repository.dart`: 211 lines
Main file after split: ~37 lines; 3 new part file(s).
- part 1: L22-65 (_auth, _firestore, _ref, create +4 more)
- part 2: L67-134 (approve)
- part 3: L136-209 (reject, reapply, _mapError)

### `lib/screens/registrar/timetables/editor_structure_bar.dart`: 211 lines
Main file after split: ~10 lines; 3 new part file(s).
- part 1: L8-92 (_barButton, _barMenu, _structureBar)
- part 2: L94-153 (_footnotePanel)
- part 3: L155-209 (_footnoteDialog)

### `lib/data/repositories/content_repository.dart`: 207 lines
Main file after split: ~37 lines; 2 new part file(s).
- part 1: L25-108 (_content, uploadContent)
- part 2: L110-205 (watchMainList, watchArchive, archiveItem, unarchiveItem +4 more)

### `lib/screens/principal/staff/application_dialogs.dart`: 207 lines
Main file after split: ~78 lines; 2 new part file(s).
- part 1: L10-148 (suggestedRolesFor, ApproveApplicationDialog, _approve, RejectApplicationDialog)
- part 2: L150-206 (_RejectApplicationDialogState)

### `lib/screens/registrar/timetables/cell_text_dialog.dart`: 202 lines
Main file after split: ~86 lines; 2 new part file(s).
- part 1: L6-88 (kCommonSlots, CellTextDialog, _program, _loadSubjects +2 more)
- part 2: L90-146 (_subjectSection)

### `lib/data/models/result_document.dart`: 201 lines
Main file after split: ~96 lines; 2 new part file(s).
- part 1: L7-92 (DocumentTemplate, ResultRow, ResultSection, ResultDetail)
- part 2: L108-128 (classes, average)

### `lib/screens/director/leader_replacement_card.dart`: 200 lines
Main file after split: ~82 lines; 2 new part file(s).
- part 1: L13-75 (LeaderReplacementCard, _run, _confirmThen, _propose)
- part 2: L134-198 (_proposal)

### `lib/data/repositories/signed_document_repository.dart`: 199 lines
Main file after split: ~30 lines; 3 new part file(s).
- part 1: L10-89 (_col, _uid, _docs, watchAll +6 more)
- part 2: L91-182 (edit, sign, setSigner, removeSigner +1 more)
- part 3: L184-197 (release, delete)

### `lib/data/services/device_access_api.dart`: 199 lines
Main file after split: ~39 lines; 2 new part file(s).
- part 1: L10-124 (DeviceAccessFailure, RegisterResult, AccessCodeStatus, RememberedDevice +8 more)
- part 2: L126-197 (devices, removeDevice, refreshSignIn, _uri +1 more)

### `lib/data/repositories/coursework_repository.dart`: 198 lines
Main file after split: ~41 lines; 2 new part file(s).
- part 1: L22-115 (_firestore, _coursework, _results, _fetch +7 more)
- part 2: L117-196 (_setDraft, _setResult, _write)

### `lib/screens/public/admission/apply_later_steps.dart`: 196 lines
Main file after split: ~10 lines; 3 new part file(s).
- part 1: L5-72 (_documentTypes, _documentMax, _documentsTotalMax, _documentsMax +4 more)
- part 2: L74-122 (_pickDocument, _pickProof)
- part 3: L124-194 (_paymentStep)

### `lib/data/models/uhpab.dart`: 193 lines
Main file after split: ~38 lines; 3 new part file(s).
- part 1: L1-90 (UhpabGrade, kUhpabPass, markError, toMap +5 more)
- part 2: L93-135 (UhpabDocument)
- part 3: L137-192 (UhpabResults)

### `lib/screens/registrar/documents/result_document_form.dart`: 191 lines
Main file after split: ~10 lines; 3 new part file(s).
- part 1: L6-22 (_field)
- part 2: L24-115 (_buildForm)
- part 3: L117-189 (_buildSection, _buildRow)

### `lib/screens/staff/auth/staff_awaiting_screen.dart`: 189 lines
Main file after split: ~83 lines; 2 new part file(s).
- part 1: L7-39 (StaffAwaitingScreen, _say, _check)
- part 2: L41-120 (_reapply, _resend)

### `lib/screens/public/public_post_widgets.dart`: 188 lines
Main file after split: ~80 lines; 2 new part file(s).
- part 1: L9-78 (formatPostDate, PostPicture, _PostPictureState, postCover)
- part 2: L80-117 (PostImage)

### `lib/screens/registrar/coursework/coursework_form.dart`: 188 lines
Main file after split: ~10 lines; 3 new part file(s).
- part 1: L6-64 (_buildHeader)
- part 2: L66-105 (_buildSubjectPicker)
- part 3: L107-186 (_buildRow)

### `lib/data/repositories/public_post_history.dart`: 187 lines
Main file after split: ~32 lines; 2 new part file(s).
- part 1: L21-101 (_posts, _uid, edit, hide +1 more)
- part 2: L103-185 (removeById, fetchLog, fetchVersions, _mapError)

### `lib/data/services/storage_service.dart`: 182 lines
Main file after split: ~36 lines; 2 new part file(s).
- part 1: L25-100 (validateBeforeUpload, uploadFile, deleteFile, urlFor +1 more)
- part 2: L102-181 (downloadForOffline, _uriFor, _headers, _errorFrom +1 more)

### `lib/data/repositories/uhpab_repository.dart`: 177 lines
Main file after split: ~34 lines; 2 new part file(s).
- part 1: L17-117 (_doc, pathOf, watch, _hold +6 more)
- part 2: L119-175 (setAllowed, _set, _write)

### `lib/screens/registrar/attendance/attendance_screen.dart`: 177 lines
Main file after split: ~85 lines; 2 new part file(s).
- part 1: L19-121 (AttendanceScreen, _disposeRows, _clearRows, _say +1 more)
- part 2: L123-142 (_discardAndLeave)

### `lib/data/models/director_report.dart`: 176 lines
Main file after split: ~65 lines; 2 new part file(s).
- part 1: L5-137 (DirectorReportType, ReportStamp, idFor, latestPerPeriod)
- part 2: L139-174 (missingPeriods, static)

### `lib/core/utils/staff_access.dart`: 175 lines
Main file after split: ~57 lines; 2 new part file(s).
- part 1: L23-138 (isPrincipalLevel, isRegistrar, isBursar, _isCustom +34 more)
- part 2: L139-173 (canIgnoreDisciplineReports, canSeeStudentBio, canEditCases, canEditPlacements +2 more)

### `lib/screens/student/start/student_pin_views.dart`: 170 lines
Main file after split: ~12 lines; 3 new part file(s).
- part 1: L9-47 (PinField, sixDigits, StudentSetPinView)
- part 2: L49-113 (_StudentSetPinViewState, StudentEnterPinView)
- part 3: L115-169 (_StudentEnterPinViewState)

### `lib/data/repositories/leadership_repository.dart`: 169 lines
Main file after split: ~35 lines; 2 new part file(s).
- part 1: L21-106 (_staff, _proposals, _roster, _uid +5 more)
- part 2: L108-167 (proposeReplacement, approve, cancel, execute +1 more)

### `lib/screens/registrar/admissions/admissions_screen.dart`: 168 lines
Main file after split: ~75 lines; 2 new part file(s).
- part 1: L12-40 (AdmissionsScreen, _reload)
- part 2: L42-121 (_list)

### `lib/screens/notices/notices_screen.dart`: 167 lines
Main file after split: ~77 lines; 2 new part file(s).
- part 1: L16-64 (NoticesScreen, _open)
- part 2: L119-165 (_body)

### `lib/screens/admin/students/student_status_dialog.dart`: 166 lines
Main file after split: ~75 lines; 1 new part file(s).
- part 1: L6-112 (StatusDetails, askStatusDetails, _StatusDetailsDialog, _save)

### `lib/screens/director/deputy_termination_card.dart`: 166 lines
Main file after split: ~92 lines; 1 new part file(s).
- part 1: L13-95 (DeputyTerminationCard, _run, _confirm, _propose +1 more)

### `lib/data/repositories/timetable_repository.dart`: 165 lines
Main file after split: ~33 lines; 2 new part file(s).
- part 1: L20-116 (_col, _uid, fetchAll, fetchDrafts +4 more)
- part 2: L118-163 (setStatus, delete, _mapError)

### `lib/data/services/notification_api.dart`: 163 lines
Main file after split: ~37 lines; 2 new part file(s).
- part 1: L10-115 (NotificationRecipient, close, recipients, registerDevice +4 more)
- part 2: L117-161 (_uri, _headers, _post, _decode)

### `lib/screens/bursar/results/result_access_screen.dart`: 163 lines
Main file after split: ~59 lines; 2 new part file(s).
- part 1: L13-87 (ResultAccessScreen, _hold, _set, _when)
- part 2: L122-161 (_list)

### `lib/screens/registrar/student_requests/student_requests_screen.dart`: 161 lines
Main file after split: ~71 lines; 1 new part file(s).
- part 1: L11-115 (StudentRequestsScreen, _reload, _decide, _confirmApprove +1 more)

### `lib/screens/staff/auth/staff_login_screen.dart`: 161 lines
Main file after split: ~100 lines; 1 new part file(s).
- part 1: L12-89 (StaffLoginScreen, _submit, _submitGoogle, _forgotPassword)

### `lib/widgets/common/auth_scaffold.dart`: 161 lines
Main file after split: ~82 lines; 1 new part file(s).
- part 1: L29-108 (theme)

### `lib/widgets/staff/phone_prompt.dart`: 160 lines
Main file after split: ~51 lines; 2 new part file(s).
- part 1: L7-86 (PhonePrompt, PhonePromptBar, _save)
- part 2: L108-158 (_bar)

### `lib/screens/registrar/placements/placement_dialog.dart`: 158 lines
Main file after split: ~85 lines; 1 new part file(s).
- part 1: L8-105 (PlacementDialog, _save, _text, _dateField)

### `lib/screens/tutor/archive/tutor_archive_screen.dart`: 157 lines
Main file after split: ~86 lines; 1 new part file(s).
- part 1: L16-90 (TutorArchiveScreen, _resolveSubject, _unarchive, _confirmAndDelete)

### `lib/screens/registrar/attendance/attendance_form.dart`: 155 lines
Main file after split: ~9 lines; 2 new part file(s).
- part 1: L6-64 (_buildHeader)
- part 2: L66-153 (_buildSubjectPicker, _buildRow)

### `lib/screens/registrar/intakes/intake_dialogs.dart`: 155 lines
Main file after split: ~63 lines; 1 new part file(s).
- part 1: L5-116 (askIntakeLabel, _IntakeLabelDialog, _IntakeLabelDialogState, askIntakeSets +2 more)

### `lib/screens/registrar/coursework/coursework_actions.dart`: 154 lines
Main file after split: ~9 lines; 2 new part file(s).
- part 1: L6-78 (_entry, _allValid, _write, _saveDrafts)
- part 2: L80-152 (_publish, _recall)

### `lib/data/repositories/staff_position_repository.dart`: 153 lines
Main file after split: ~32 lines; 2 new part file(s).
- part 1: L20-100 (_firestore, _auth, _positions, fetchSelectable +4 more)
- part 2: L102-151 (removePosition, _staffInPosition, _mapError)

### `lib/screens/registrar/timetables/editor_file_actions.dart`: 152 lines
Main file after split: ~9 lines; 2 new part file(s).
- part 1: L6-90 (_editDetails, _editFootnotes, _save, _togglePublish)
- part 2: L92-150 (_delete, _confirmLeave)

### `lib/data/repositories/fee_records_write.dart`: 148 lines
Main file after split: ~7 lines; 2 new part file(s).
- part 1: L4-85 (create)
- part 2: L87-146 (setTuition, recordPayment)

### `lib/screens/registrar/timetables/timetable_grid.dart`: 148 lines
Main file after split: ~63 lines; 1 new part file(s).
- part 1: L7-146 (CellRange, columnLabel, rangeLabel, _headerBox +2 more)

### `lib/data/models/coursework.dart`: 146 lines
Main file after split: ~47 lines; 2 new part file(s).
- part 1: L1-121 (CourseworkPart, kCourseworkParts, kCourseworkMax, kCourseworkPass +2 more)
- part 2: L123-144 (copyWith, statusLabel)

### `lib/data/repositories/intake_repository.dart`: 146 lines
Main file after split: ~37 lines; 2 new part file(s).
- part 1: L25-114 (_intakes, watchAll, get, create +3 more)
- part 2: L116-144 (_edit, _uid, _write)

### `lib/data/repositories/verification_repository.dart`: 146 lines
Main file after split: ~26 lines; 2 new part file(s).
- part 1: L11-90 (_firestore, _switches, _actions, _uid +6 more)
- part 2: L92-144 (queueInBatch, decide, _run)

### `lib/screens/registrar/reentry/reentry_list_screen.dart`: 146 lines
Main file after split: ~71 lines; 1 new part file(s).
- part 1: L17-144 (ReentryListScreen, _load, _open, _list +1 more)

### `lib/screens/staff/assistants/my_assistants_screen.dart`: 145 lines
Main file after split: ~90 lines; 1 new part file(s).
- part 1: L17-78 (MyAssistantsScreen, _snack, _toggle)

### `lib/screens/registrar/uhpab/registration_card.dart`: 144 lines
Main file after split: ~97 lines; 1 new part file(s).
- part 1: L4-64 (RegistrationCard, _savedIds, _papers, _save)

### `lib/screens/bursar/add/bursar_add_fee_actions.dart`: 142 lines
Main file after split: ~9 lines; 2 new part file(s).
- part 1: L6-73 (_fillTuition, _find)
- part 2: L75-140 (_save)

### `lib/screens/student/fees/student_fees_screen.dart`: 140 lines
Main file after split: ~76 lines; 1 new part file(s).
- part 1: L12-99 (StudentFeesScreen, _show, _required, _question)

### `lib/screens/registrar/admissions/admission_letter_form.dart`: 138 lines
Main file after split: ~78 lines; 1 new part file(s).
- part 1: L3-76 (AdmissionLetterControllers, _pickDate)

### `lib/screens/registrar/timetables/timetable_viewer_screen.dart`: 138 lines
Main file after split: ~76 lines; 1 new part file(s).
- part 1: L12-73 (TimetableViewerScreen, _TimetableViewerScreenState)

### `lib/screens/student/start/student_claim_view.dart`: 138 lines
Main file after split: ~98 lines; 1 new part file(s).
- part 1: L11-67 (StudentClaimView, _pickDate, _submit, _askRegistrar)

### `lib/screens/public/public_review_screen.dart`: 137 lines
Main file after split: ~100 lines; 1 new part file(s).
- part 1: L12-62 (PublicReviewScreen, _load, _decide)

### `lib/screens/registrar/discipline/case_dialog.dart`: 137 lines
Main file after split: ~93 lines; 1 new part file(s).
- part 1: L9-74 (CaseDialog, _save)

### `lib/data/models/uhpab_registration.dart`: 136 lines
Main file after split: ~29 lines; 2 new part file(s).
- part 1: L3-104 (PaperRef, RegisteredPaper, fromRecord, isFor +3 more)
- part 2: L106-134 (candidates)

### `lib/screens/admin/students/admin_students_actions.dart`: 136 lines
Main file after split: ~9 lines; 2 new part file(s).
- part 1: L6-66 (_createStudent)
- part 2: L68-134 (_changeStatus)

### `lib/screens/verification/pending_action_card.dart`: 136 lines
Main file after split: ~62 lines; 1 new part file(s).
- part 1: L16-95 (PendingActionCard, action, _reject, _decide)

### `lib/screens/registrar/timetables/timetable_list_actions.dart`: 135 lines
Main file after split: ~9 lines; 2 new part file(s).
- part 1: L6-85 (_load, _create, _duplicate)
- part 2: L87-133 (_togglePublish, _delete)

### `lib/screens/shared/profile/profile_screen.dart`: 135 lines
Main file after split: ~94 lines; 1 new part file(s).
- part 1: L14-79 (ProfileScreen, _load, _save)

### `lib/screens/tutor/settings/tutor_settings_screen.dart`: 135 lines
Main file after split: ~73 lines; 1 new part file(s).
- part 1: L13-86 (TutorSettingsScreen, _say, _logOut, _resign)

### `lib/screens/tutor/subject/tutor_subject_actions.dart`: 135 lines
Main file after split: ~7 lines; 2 new part file(s).
- part 1: L4-80 (_resolveSubject, _downloadAndOpen, _archive)
- part 2: L82-133 (_changeCategory)

### `lib/core/errors/app_failure.dart`: 133 lines
Main file after split: ~3 lines; 2 new part file(s).
- part 1: L1-104 (AppFailure, AuthFailure, InvalidCredentialsFailure, AccountSuspendedFailure +12 more)
- part 2: L106-132 (FeeRecordExists, SentForApproval, UnknownFailure, OfflineFailure)

### `lib/core/utils/fee_export.dart`: 133 lines
Main file after split: ~10 lines; 2 new part file(s).
- part 1: L8-46 (_programme, feesCsv, owingUpTo)
- part 2: L48-132 (clearancePdf, _pdfText)

### `lib/screens/student/start/student_reset_pin_view.dart`: 132 lines
Main file after split: ~97 lines; 1 new part file(s).
- part 1: L9-62 (StudentResetPinView, _pickDate, _submit, _required)

### `lib/providers/tutor_provider.dart`: 131 lines
Main file after split: ~33 lines; 2 new part file(s).
- part 1: L21-108 (lastError, isProcessing, watchOwnAssignments, getOwnAssignedSubjects +6 more)
- part 2: L110-129 (updateTutorStatus)

### `lib/screens/principal/staff/applications_list.dart`: 131 lines
Main file after split: ~50 lines; 1 new part file(s).
- part 1: L10-129 (ApplicationsList, _snack, _approve, _reject +1 more)

### `lib/screens/bursar/admissions/payment_dialogs.dart`: 130 lines
Main file after split: ~10 lines; 2 new part file(s).
- part 1: L8-94 (showPaymentProof, confirmPayment, askRejectReason, _ReasonDialog)
- part 2: L96-129 (_ReasonDialogState)

### `lib/screens/director/director_reports_screen.dart`: 130 lines
Main file after split: ~57 lines; 1 new part file(s).
- part 1: L12-128 (DirectorReportsScreen, _section, _row, _day)

### `lib/screens/registrar/placements/placements_screen.dart`: 130 lines
Main file after split: ~81 lines; 1 new part file(s).
- part 1: L13-71 (PlacementsScreen, _studentNumber, _say, _edit +1 more)

### `lib/screens/tutor/upload/tutor_upload_actions.dart`: 130 lines
Main file after split: ~9 lines; 2 new part file(s).
- part 1: L6-71 (_pickFile, _clearFile, _canUpload)
- part 2: L73-128 (_upload, _resolveSubject)

### `lib/data/repositories/student_bio_repository.dart`: 128 lines
Main file after split: ~37 lines; 2 new part file(s).
- part 1: L29-95 (copyable, _doc, load, officialPhoto +1 more)
- part 2: L97-126 (save)

### `lib/widgets/profile/photo_crop_screen.dart`: 127 lines
Main file after split: ~54 lines; 1 new part file(s).
- part 1: L8-102 (PhotoCropScreen, _measure, _use, _crop)

### `lib/screens/bursar/detail/payment_dialog.dart`: 126 lines
Main file after split: ~87 lines; 1 new part file(s).
- part 1: L9-65 (PaymentDialog, _save)

### `lib/data/repositories/director_report_repository.dart`: 124 lines
Main file after split: ~26 lines; 2 new part file(s).
- part 1: L20-107 (_reports, watchAll, release)
- part 2: L109-122 (_guard)

### `lib/screens/public/public_compose_actions.dart`: 124 lines
Main file after split: ~9 lines; 2 new part file(s).
- part 1: L6-51 (_pickDate, _pickFiles)
- part 2: L53-122 (_submit)

### `lib/data/repositories/question_repository.dart`: 123 lines
Main file after split: ~28 lines; 2 new part file(s).
- part 1: L13-108 (QuestionFailure, _db, _user, _all +8 more)
- part 2: L110-121 (_write)

### `lib/screens/admin/structure/subject_topics_dialog.dart`: 123 lines
Main file after split: ~85 lines; 1 new part file(s).
- part 1: L3-52 (SubjectTopicsDialog, _add)

### `lib/data/models/trash_item.dart`: 122 lines
Main file after split: ~32 lines; 1 new part file(s).
- part 1: L3-121 (TrashKind, originalId, fromMap, matches +3 more)

### `lib/screens/registrar/signed/signed_documents_screen.dart`: 122 lines
Main file after split: ~16 lines; 2 new part file(s).
- part 1: L14-62 (SignedDocumentsScreen)
- part 2: L64-121 (_DocumentList)

### `lib/screens/shared/role_select_screen.dart`: 122 lines
Main file after split: ~87 lines; 1 new part file(s).
- part 1: L87-121 (_RoleButton)

### `lib/screens/student/settings/change_pin_dialog.dart`: 122 lines
Main file after split: ~81 lines; 1 new part file(s).
- part 1: L10-68 (ChangePinDialog, _submit)

### `lib/screens/director/director_home_screen.dart`: 121 lines
Main file after split: ~91 lines; 1 new part file(s).
- part 1: L17-68 (DirectorHomeScreen, _registerNotificationDevice, _showPushAlert, _openNotices +1 more)

### `lib/screens/director/director_updates.dart`: 121 lines
Main file after split: ~90 lines; 1 new part file(s).
- part 1: L11-41 (recentReportGroups, DirectorUpdates)

### `lib/screens/registrar/admissions/interview_section.dart`: 121 lines
Main file after split: ~51 lines; 1 new part file(s).
- part 1: L8-85 (InterviewSection, _record, _askReason)

### `lib/data/models/staff_account.dart`: 120 lines
Main file after split: ~90 lines; 1 new part file(s).
- part 1: L6-119 (StaffStatus, isActive, hasPhone, hasRole +3 more)

### `lib/screens/bursar/admissions/pay_to_screen.dart`: 120 lines
Main file after split: ~71 lines; 1 new part file(s).
- part 1: L9-83 (_networks, PayToScreen, _load, _save)

### `lib/data/repositories/deputy_action_repository.dart`: 119 lines
Main file after split: ~30 lines; 2 new part file(s).
- part 1: L20-102 (_staff, _proposals, _uid, watchOpen +4 more)
- part 2: L104-117 (_guard)

### `lib/data/models/content_item.dart`: 118 lines
Main file after split: ~77 lines; 1 new part file(s).
- part 1: L47-116 (isOwnedBy, copyWith, toFirestore)

### `lib/data/models/student_fee.dart`: 118 lines
Main file after split: ~55 lines; 1 new part file(s).
- part 1: L4-117 (FeeStatus, idFor, normalizeNumber, numberError +4 more)

### `lib/data/repositories/notice_repository.dart`: 118 lines
Main file after split: ~28 lines; 2 new part file(s).
- part 1: L19-87 (_notices, _uid, watchMine, markRead +2 more)
- part 2: L89-116 (send)

### `lib/data/repositories/fee_repository.dart`: 117 lines
Main file after split: ~38 lines; 1 new part file(s).
- part 1: L25-115 (_fees, watchAll, watch, watchPayments +8 more)

### `lib/screens/admin/students/student_admission_fields.dart`: 116 lines
Main file after split: ~9 lines; 2 new part file(s).
- part 1: L9-86 (_selectedIntake, _buildIntakeFields, _buildNumberFields, _refreshAdmissionDefaults)
- part 2: L88-114 (_suggestNumber, _parseSet)

### `lib/screens/notices/student_notice_compose_screen.dart`: 116 lines
Main file after split: ~74 lines; 1 new part file(s).
- part 1: L7-114 (StudentNoticeComposeScreen, _send, _chip, _label)

### `lib/screens/registrar/intakes/intake_card.dart`: 116 lines
Main file after split: ~75 lines; 1 new part file(s).
- part 1: L17-61 (_state, _run, _editSets, _verify)

### `lib/widgets/forms/academic_structure_picker.dart`: 116 lines
Main file after split: ~64 lines; 1 new part file(s).
- part 1: L4-73 (AcademicStructurePicker, _availableYears, _availableSemesters, _onTrackChanged +2 more)

### `lib/data/repositories/discipline_repository.dart`: 115 lines
Main file after split: ~25 lines; 2 new part file(s).
- part 1: L15-57 (_firestore, _cases, _visible, newId +3 more)
- part 2: L59-113 (save)

### `lib/data/services/entry_access.dart`: 115 lines
Main file after split: ~8 lines; 2 new part file(s).
- part 1: L6-61 (EntryOptions)
- part 2: L63-114 (EntryAccess)

### `lib/providers/content_provider.dart`: 115 lines
Main file after split: ~29 lines; 1 new part file(s).
- part 1: L18-113 (isUploading, uploadProgress, lastError, watchMainList +8 more)

### `lib/screens/admin/students/student_claims_screen.dart`: 115 lines
Main file after split: ~65 lines; 1 new part file(s).
- part 1: L6-67 (StudentClaimsScreen, _decide)

### `lib/screens/principal/archive/archive_tile.dart`: 115 lines
Main file after split: ~67 lines; 1 new part file(s).
- part 1: L30-78 (_act)

### `lib/screens/registrar/uhpab/sitting_dialog.dart`: 113 lines
Main file after split: ~82 lines; 1 new part file(s).
- part 1: L4-54 (SittingEntry, SittingDialog, _save)

### `lib/screens/admin/structure/add_subject_dialog.dart`: 112 lines
Main file after split: ~60 lines; 1 new part file(s).
- part 1: L7-70 (AddSubjectDialog, _submit)

### `lib/screens/admin/tutors/tutor_assignment_list.dart`: 111 lines
Main file after split: ~53 lines; 1 new part file(s).
- part 1: L8-71 (TutorAssignmentList, _subjectName, _remove)

### `lib/screens/public/public_home_screen.dart`: 111 lines
Main file after split: ~91 lines; 1 new part file(s).
- part 1: L11-49 (PublicHomeScreen, _newPost, _review, _openLog)

### `lib/screens/registrar/reentry/student_history_screen.dart`: 111 lines
Main file after split: ~45 lines; 1 new part file(s).
- part 1: L13-109 (StudentHistoryScreen, _load, _body)

### `lib/screens/registrar/uhpab/uhpab_sittings_actions.dart`: 111 lines
Main file after split: ~9 lines; 2 new part file(s).
- part 1: L6-69 (_saveRegistration, _record)
- part 2: L71-109 (_correct)

### `lib/widgets/content/subject_progress_card.dart`: 111 lines
Main file after split: ~41 lines; 1 new part file(s).
- part 1: L12-109 (SubjectProgressCard, _edit, _card)

### `lib/screens/bursar/detail/guardian_dialog.dart`: 110 lines
Main file after split: ~73 lines; 1 new part file(s).
- part 1: L7-63 (GuardianDialog, _save)

### `lib/screens/public/admission/apply_steps.dart`: 110 lines
Main file after split: ~9 lines; 2 new part file(s).
- part 1: L7-93 (_programmeStep, _personalStep)
- part 2: L95-108 (_pickBirthDate)

### `lib/data/models/school_bio.dart`: 109 lines
Main file after split: ~52 lines; 1 new part file(s).
- part 1: L3-108 (maxImageBytes, SchoolCode, schoolCodeLabels, code +4 more)

### `lib/screens/public/admission/apply_send.dart`: 108 lines
Main file after split: ~9 lines; 2 new part file(s).
- part 1: L8-59 (_send, _pdf)
- part 2: L61-106 (_done)

### `lib/screens/bursar/bulk/bursar_bulk_tuition_actions.dart`: 107 lines
Main file after split: ~9 lines; 2 new part file(s).
- part 1: L6-74 (_chooseClass, _review)
- part 2: L76-105 (_confirm)

### `lib/data/services/verification_gate.dart`: 106 lines
Main file after split: ~19 lines; 1 new part file(s).
- part 1: L13-105 (hold, holdLazy, waits, waitingName +2 more)

### `lib/providers/structure_provider.dart`: 106 lines
Main file after split: ~31 lines; 1 new part file(s).
- part 1: L20-104 (selectedTrack, selectedYear, selectedSemester, lastError +10 more)

### `lib/data/services/local_data_cleaner.dart`: 105 lines
Main file after split: ~19 lines; 1 new part file(s).
- part 1: L13-103 (pendingWritesSent, afterSignOut, afterSignIn, clearSavedRecordsIfPending +1 more)

### `lib/screens/registrar/semester/semester_calendar_card.dart`: 105 lines
Main file after split: ~53 lines; 1 new part file(s).
- part 1: L20-75 (_clamp, _pick, _row, _note)

### `lib/screens/student/dashboard/student_notice_bell.dart`: 105 lines
Main file after split: ~57 lines; 1 new part file(s).
- part 1: L10-89 (StudentNoticeBell, _load, _open)

### `lib/data/repositories/attendance_repository.dart`: 104 lines
Main file after split: ~19 lines; 1 new part file(s).
- part 1: L13-102 (_firestore, _records, watch, forSubject +1 more)

### `lib/screens/progress/teaching_progress_screen.dart`: 104 lines
Main file after split: ~48 lines; 1 new part file(s).
- part 1: L13-102 (TeachingProgressScreen, _list)

### `lib/screens/student/results/student_uhpab_screen.dart`: 104 lines
Main file after split: ~95 lines; 1 new part file(s).
- part 1: L12-26 (StudentUhpabScreen, _load)

### `lib/widgets/profile/pick_photo.dart`: 104 lines
Main file after split: ~13 lines; 2 new part file(s).
- part 1: L11-68 (_Source, pickPhoto)
- part 2: L70-103 (_read)

### `lib/data/repositories/profile_repository.dart`: 103 lines
Main file after split: ~32 lines; 1 new part file(s).
- part 1: L8-101 (UserProfile, _db, _uid, _changed +6 more)

### `lib/screens/admin/students/student_account_section.dart`: 103 lines
Main file after split: ~33 lines; 1 new part file(s).
- part 1: L12-84 (_run, _unlink, _move)

### `lib/screens/tutor/upload/category_picker.dart`: 103 lines
Main file after split: ~66 lines; 1 new part file(s).
- part 1: L7-55 (CategoryPicker, _loadMine, _choices)

### `lib/screens/principal/archive/archive_screen.dart`: 102 lines
Main file after split: ~74 lines; 1 new part file(s).
- part 1: L15-48 (ArchiveScreen, _list)

### `lib/screens/principal/staff/roles_dialog.dart`: 101 lines
Main file after split: ~72 lines; 1 new part file(s).
- part 1: L9-43 (RolesDialog, _save)

### `lib/screens/questions/question_card.dart`: 101 lines
Main file after split: ~69 lines; 1 new part file(s).
- part 1: L69-100 (QuestionList)

### `lib/screens/setup/director_setup_screen.dart`: 101 lines
Main file after split: ~58 lines; 1 new part file(s).
- part 1: L11-58 (DirectorSetupScreen, _continue)

## Stage 4: Dart category B (33 files)

### `lib/providers/student_provider.dart`: 551 lines
Main file after split: ~125 lines; 6 new part file(s). Longest single unit: 54 lines.
- part 1: L16-166 (StudentStage, _claimPinUntil, _forceNewToken, stage +13 more)
- part 2: L170-244 (syncAccount, _watchExpiry, _reset, _show +2 more)
- part 3: L246-312 (_resolve, _requestState, _failure)
- part 4: L314-404 (_enter, retry, startClaim, cancelClaim +2 more)
- part 5: L406-501 (acceptClaim, setPin, submitPin, startPinReset +4 more)
- part 6: L503-541 (resendVerification, clearError, endPinSession, clearSession +1 more)

### `lib/providers/auth_provider.dart`: 506 lines
Main file after split: ~126 lines; 6 new part file(s). Longest single unit: 65 lines.
- part 1: L23-168 (LoginDoor, firebaseUser, isStudentAccount, resolvedRole +16 more)
- part 2: L170-209 (registerTutor)
- part 3: L211-275 (registerApplicant)
- part 4: L277-354 (completeGoogleRegistration, _undoRegistration, checkEmailVerified)
- part 5: L356-448 (reapply, resendVerification, sendPasswordReset, signIn +2 more)
- part 6: L450-504 (pickGoogleCredential, signInWithCredential, signOut, clearError)

### `lib/screens/registrar/admissions/admit_applicant_screen.dart`: 332 lines
Main file after split: ~146 lines; 3 new part file(s). Longest single unit: 65 lines.
- part 1: L20-142 (AdmitApplicantScreen, _trackLabel, _loadTemplate, _load +2 more)
- part 2: L144-229 (_admit, _carryOver)
- part 3: L231-254 (_sure)

### `lib/data/models/uhpab_attempt.dart`: 301 lines
Main file after split: ~145 lines; 2 new part file(s). Longest single unit: 92 lines.
- part 1: L3-206 (SittingOutcome, kFailedAttemptsLimit, asPublished, id +3 more)
- part 2: L209-300 (AttemptsLedger)

### `lib/screens/public/admission/apply_screen.dart`: 285 lines
Main file after split: ~126 lines; 3 new part file(s). Longest single unit: 30 lines.
- part 1: L28-140 (admissionReferenceKey, _stepNames, ApplyScreen, _keepDraft +3 more)
- part 2: L142-212 (_back, _restoredNotice, _heading, _field)
- part 3: L214-241 (_formBody)

### `lib/screens/director/principal_actions_screen.dart`: 272 lines
Main file after split: ~123 lines; 2 new part file(s). Longest single unit: 46 lines.
- part 1: L24-125 (PrincipalActionsScreen, _tell, _run, _confirm +2 more)
- part 2: L127-270 (_execute, _proposalWidgets)

### `lib/screens/registrar/documents/result_document_screen.dart`: 258 lines
Main file after split: ~130 lines; 2 new part file(s). Longest single unit: 42 lines.
- part 1: L33-128 (ResultDocumentScreen, (int, int)? _only;, _fill, _choose +1 more)
- part 2: L130-200 (_keepForSigning, _saveTemplate, _change)

### `lib/screens/director/school_bio_screen.dart`: 246 lines
Main file after split: ~121 lines; 2 new part file(s). Longest single unit: 46 lines.
- part 1: L17-141 (SchoolBioScreen, _load, _save, _field)
- part 2: L199-244 (_form)

### `lib/screens/registrar/uhpab/uhpab_sittings_screen.dart`: 234 lines
Main file after split: ~120 lines; 2 new part file(s). Longest single unit: 85 lines.
- part 1: L23-121 (UhpabSittingsScreen, _number, _person, _year +2 more)
- part 2: L148-232 (_body)

### `lib/screens/registrar/bio/student_bio_screen.dart`: 222 lines
Main file after split: ~138 lines; 1 new part file(s). Longest single unit: 30 lines.
- part 1: L13-136 (StudentBioScreen, _run, _open, _save +1 more)

### `lib/screens/bursar/admissions/application_payments_screen.dart`: 202 lines
Main file after split: ~109 lines; 2 new part file(s). Longest single unit: 49 lines.
- part 1: L14-73 (_filters, ApplicationPaymentsScreen, _reload, _decide)
- part 2: L75-123 (_card)

### `lib/data/models/public_post.dart`: 187 lines
Main file after split: ~105 lines; 1 new part file(s). Longest single unit: 40 lines.
- part 1: L4-147 (PublicCategory, PublicCategoryInfo, PostStatus, isPublished +7 more)

### `lib/screens/admin/tutors/assign_subject_dialog.dart`: 184 lines
Main file after split: ~101 lines; 1 new part file(s). Longest single unit: 40 lines.
- part 1: L9-182 (AssignSubjectDialog, _topicsSection, _assign)

### `lib/screens/principal/staff/principal_staff_screen.dart`: 181 lines
Main file after split: ~120 lines; 1 new part file(s). Longest single unit: 12 lines.
- part 1: L28-100 (PrincipalStaffScreen, _viewerIsPrincipal, _canManage, _snack +4 more)

### `lib/screens/admin/structure/admin_structure_screen.dart`: 177 lines
Main file after split: ~117 lines; 1 new part file(s). Longest single unit: 18 lines.
- part 1: L21-103 (AdminStructureScreen, _askName, _say, _addUnits +2 more)

### `lib/screens/bursar/add/bursar_add_fee_screen.dart`: 177 lines
Main file after split: ~158 lines; 1 new part file(s). Longest single unit: 10 lines.
- part 1: L18-74 (BursarAddFeeScreen, static)

### `lib/data/models/timetable.dart`: 176 lines
Main file after split: ~130 lines; 1 new part file(s). Longest single unit: 43 lines.
- part 1: L70-119 (key, isPublished, cell, copyWith)

### `lib/screens/registrar/coursework/coursework_screen.dart`: 175 lines
Main file after split: ~124 lines; 1 new part file(s). Longest single unit: 19 lines.
- part 1: L21-102 (CourseworkScreen, _disposeRows, _clearRows, _confirm +2 more)

### `lib/screens/registrar/timetables/timetable_list_screen.dart`: 174 lines
Main file after split: ~119 lines; 1 new part file(s). Longest single unit: 22 lines.
- part 1: L25-99 (TimetableListScreen, TimetableListBody, _refresh, _snack +1 more)

### `lib/screens/bursar/bulk/bursar_bulk_tuition_screen.dart`: 173 lines
Main file after split: ~125 lines; 1 new part file(s). Longest single unit: 20 lines.
- part 1: L12-93 (BursarBulkTuitionScreen, _run, _save, _cancelEdit)

### `lib/screens/principal/staff/edit_staff_dialog.dart`: 170 lines
Main file after split: ~136 lines; 1 new part file(s). Longest single unit: 17 lines.
- part 1: L13-75 (EditStaffDialog, _hasEditablePosition, _loadPositions)

### `lib/screens/admin/students/admin_students_screen.dart`: 168 lines
Main file after split: ~156 lines; 1 new part file(s). Longest single unit: 7 lines.
- part 1: L34-166 (AdminStudentsScreen, _openBio, _statusLabel)

### `lib/data/models/student_record.dart`: 164 lines
Main file after split: ~139 lines; 1 new part file(s). Longest single unit: 21 lines.
- part 1: L73-162 (personKey, isActive, isEnrolled, toFirestore)

### `lib/screens/discipline/report_dialog.dart`: 161 lines
Main file after split: ~106 lines; 1 new part file(s). Longest single unit: 17 lines.
- part 1: L13-91 (ReportDialog, _run, _find, _send)

### `lib/screens/director/director_profile_screen.dart`: 160 lines
Main file after split: ~113 lines; 1 new part file(s). Longest single unit: 22 lines.
- part 1: L19-97 (DirectorProfileScreen, _load, _save, _limit)

### `lib/screens/public/public_edit_screen.dart`: 158 lines
Main file after split: ~105 lines; 1 new part file(s). Longest single unit: 30 lines.
- part 1: L9-81 (PublicEditScreen, _pickDate, _save)

### `lib/screens/principal/staff/add_staff_dialog.dart`: 154 lines
Main file after split: ~122 lines; 1 new part file(s). Longest single unit: 24 lines.
- part 1: L10-66 (AddStaffDialog, _submit)

### `lib/screens/public/public_feed.dart`: 153 lines
Main file after split: ~110 lines; 1 new part file(s). Longest single unit: 10 lines.
- part 1: L13-80 (Feed, _load, _refresh, _open +1 more)

### `lib/screens/director/invite_dialog.dart`: 148 lines
Main file after split: ~106 lines; 1 new part file(s). Longest single unit: 25 lines.
- part 1: L10-70 (InviteDialog, _send)

### `lib/screens/tutor/dashboard/tutor_dashboard_screen.dart`: 135 lines
Main file after split: ~105 lines; 1 new part file(s). Longest single unit: 8 lines.
- part 1: L23-76 (TutorDashboardScreen, _registerNotificationDevice, _showPushAlert, _openNotices +1 more)

### `lib/core/router/app_routes.dart`: 130 lines
Main file after split: ~129 lines; 1 new part file(s). Longest single unit: 1 lines.
- part 1: L12-14 (registrarTimetableEdit, timetableView)

### `lib/widgets/staff/staff_drawer.dart`: 125 lines
Main file after split: ~125 lines; 0 new part file(s). Longest single unit: 0 lines.

### `lib/screens/tutor/subject/content_item_tile.dart`: 115 lines
Main file after split: ~114 lines; 1 new part file(s). Longest single unit: 1 lines.
- part 1: L114-114 (_ContentAction)

## Stage 6: Dart category C (44 files; permission given)

Each oversize unit is listed with where it can be cut. Line ranges come from the structure scan; I confirm each cut point by reading the file before editing it.

### `lib/data/services/pending_action_executor.dart`: 327 lines
- Oversize unit `_apply` L56-249 (194 lines). Cut at the largest repeated child; each cut becomes a named helper in a part file, called from the same place.
  - helper 1: L56-102 (47 lines), starts `Future<void> _apply(`
  - helper 2: L103-137 (35 lines), starts `UhpabUnit.fromMap(text('subjectId'), p['unit']`
  - helper 3: L138-206 (69 lines), starts `UhpabRegistration.fromRecord(`
  - helper 4: L207-249 (43 lines), starts `FeePayment(`
- Everything else in the file follows the category A rules: 3 part file(s) after the cut.

### `lib/core/router/router_guard.dart`: 322 lines
- Oversize unit `routerGuard` L12-321 (310 lines). Statement function: each block becomes a private function with the same body, called in the same order; early `return`s keep their meaning because each helper returns the same type.
  - helper 1: L12-68 (57 lines), starts `String? routerGuard(`
  - helper 2: L69-109 (41 lines), starts `if (isEntryRoute) {`
  - helper 3: L110-193 (84 lines), starts `// --- Principal, Registrar, Bursar ---`
  - helper 4: L194-260 (67 lines), starts `// --- Notices ---`
  - helper 5: L261-321 (61 lines), starts `// --- Student ---`
- Everything else in the file follows the category A rules: 1 part file(s) after the cut.

### `lib/widgets/staff/section_drawers.dart`: 310 lines
- Oversize unit `appDrawer` L8-285 (278 lines). Cut at the largest repeated child; each cut becomes a named helper in a part file, called from the same place.
  - helper 1: L8-50 (43 lines), starts `/// Staff drawer, filtered by StaffAccess. [cu`
  - helper 2: L51-169 (119 lines), starts `DrawerEntry(`
  - helper 3: L170-249 (80 lines), starts `DrawerEntry(`
  - helper 4: L250-285 (36 lines), starts `DrawerSection(`
- Everything else in the file follows the category A rules: 2 part file(s) after the cut.

### `lib/data/repositories/student_reentry_repository.dart`: 309 lines
- Oversize unit `reenter` L70-182 (113 lines). Cut at the largest repeated child; each cut becomes a named helper in a part file, called from the same place.
- Everything else in the file follows the category A rules: 4 part file(s) after the cut.

### `lib/screens/registrar/admissions/admission_detail_screen.dart`: 300 lines
- Oversize unit `build` L178-298 (121 lines). Widget tree: each large child becomes a private `StatelessWidget` (or a `_buildX` method in an extension part) that receives what it uses.
  - helper 1: L178-242 (65 lines), starts `@override`
  - helper 2: L243-298 (56 lines), starts `Padding(`
- Everything else in the file follows the category A rules: 2 part file(s) after the cut.

### `lib/screens/registrar/uhpab/uhpab_publish_screen.dart`: 287 lines
- Oversize unit `_content` L158-285 (128 lines). Cut at the largest repeated child; each cut becomes a named helper in a part file, called from the same place.
  - helper 1: L158-231 (74 lines), starts `List<Widget> _content(BuildContext context) {`
  - helper 2: L232-285 (54 lines), starts `CheckboxListTile(`
- Everything else in the file follows the category A rules: 2 part file(s) after the cut.

### `lib/screens/staff/auth/staff_register_screen.dart`: 286 lines
- Oversize unit `build` L154-284 (131 lines). Widget tree: each large child becomes a private `StatelessWidget` (or a `_buildX` method in an extension part) that receives what it uses.
  - helper 1: L154-228 (75 lines), starts `@override`
  - helper 2: L229-284 (56 lines), starts `AppTextField(`
- Everything else in the file follows the category A rules: 2 part file(s) after the cut.

### `lib/screens/registrar/departed/departed_tutors_screen.dart`: 278 lines
- Everything else in the file follows the category A rules: 3 part file(s) after the cut.

### `lib/screens/admin/students/student_detail_screen.dart`: 275 lines
- Oversize unit `build` L62-273 (212 lines). Widget tree: each large child becomes a private `StatelessWidget` (or a `_buildX` method in an extension part) that receives what it uses.
  - helper 1: L62-69 (8 lines), starts `@override`
  - helper 2: L70-187 (118 lines), starts `Row(`
  - helper 3: L188-222 (35 lines), starts `OutlinedButton.icon(`
  - helper 4: L223-273 (51 lines), starts `OutlinedButton.icon(`
- Everything else in the file follows the category A rules: 1 part file(s) after the cut.

### `lib/screens/principal/reports/release_report_screen.dart`: 255 lines
- Oversize unit `build` L154-253 (100 lines). Widget tree: each large child becomes a private `StatelessWidget` (or a `_buildX` method in an extension part) that receives what it uses.
  - helper 1: L154-227 (74 lines), starts `@override`
  - helper 2: L228-253 (26 lines), starts `FilledButton(`
- Everything else in the file follows the category A rules: 2 part file(s) after the cut.

### `lib/screens/director/director_people_screen.dart`: 251 lines
- Oversize unit `build` L153-249 (97 lines). Widget tree: each large child becomes a private `StatelessWidget` (or a `_buildX` method in an extension part) that receives what it uses.
  - helper 1: L153-228 (76 lines), starts `@override`
  - helper 2: L229-249 (21 lines), starts `const ListTile(title: Text('Removed Directors'`
- Everything else in the file follows the category A rules: 2 part file(s) after the cut.

### `lib/widgets/device/device_access_tiles.dart`: 249 lines
- Everything else in the file follows the category A rules: 3 part file(s) after the cut.

### `lib/screens/tutor/upload/tutor_upload_screen.dart`: 238 lines
- Oversize unit `build` L107-235 (129 lines). Widget tree: each large child becomes a private `StatelessWidget` (or a `_buildX` method in an extension part) that receives what it uses.
  - helper 1: L107-180 (74 lines), starts `@override`
  - helper 2: L181-235 (55 lines), starts `const SizedBox(height: 8),`
- Everything else in the file follows the category A rules: 1 part file(s) after the cut.

### `lib/screens/registrar/timetables/timetable_editor_screen.dart`: 236 lines
- Oversize unit `build` L92-234 (143 lines). Widget tree: each large child becomes a private `StatelessWidget` (or a `_buildX` method in an extension part) that receives what it uses.
  - helper 1: L92-142 (51 lines), starts `@override`
  - helper 2: L143-219 (77 lines), starts `IconButton(`
  - helper 3: L220-234 (15 lines), starts `Container(`
- Everything else in the file follows the category A rules: 1 part file(s) after the cut.

### `lib/screens/registrar/timetables/timetable_details_dialog.dart`: 232 lines
- Oversize unit `build` L130-230 (101 lines). Widget tree: each large child becomes a private `StatelessWidget` (or a `_buildX` method in an extension part) that receives what it uses.
  - helper 1: L130-204 (75 lines), starts `@override`
  - helper 2: L205-230 (26 lines), starts `const SizedBox(height: 16),`
- Everything else in the file follows the category A rules: 1 part file(s) after the cut.

### `lib/screens/staff/home/staff_home_screen.dart`: 227 lines
- Oversize unit `build` L95-225 (131 lines). Widget tree: each large child becomes a private `StatelessWidget` (or a `_buildX` method in an extension part) that receives what it uses.
  - helper 1: L95-161 (67 lines), starts `@override`
  - helper 2: L162-225 (64 lines), starts `const SizedBox(height: 8),`
- Everything else in the file follows the category A rules: 1 part file(s) after the cut.

### `lib/screens/public/public_compose_screen.dart`: 225 lines
- Oversize unit `build` L49-223 (175 lines). Widget tree: each large child becomes a private `StatelessWidget` (or a `_buildX` method in an extension part) that receives what it uses.
  - helper 1: L49-104 (56 lines), starts `@override`
  - helper 2: L105-178 (74 lines), starts `TextFormField(`
  - helper 3: L179-223 (45 lines), starts `TextFormField(`
- Everything else in the file follows the category A rules: 1 part file(s) after the cut.

### `lib/core/utils/result_pdf.dart`: 219 lines
- Oversize unit `resultPdf` L61-218 (158 lines). Cut at the largest repeated child; each cut becomes a named helper in a part file, called from the same place.
- Everything else in the file follows the category A rules: 2 part file(s) after the cut.

### `lib/data/models/pending_action.dart`: 215 lines
- Oversize unit `enum PendingType {` L18-120 (103 lines). Cut at the largest repeated child; each cut becomes a named helper in a part file, called from the same place.
- Everything else in the file follows the category A rules: 3 part file(s) after the cut.

### `lib/screens/admin/tutors/tutor_tile.dart`: 209 lines
- Oversize unit `build` L31-123 (93 lines). Widget tree: each large child becomes a private `StatelessWidget` (or a `_buildX` method in an extension part) that receives what it uses.
  - helper 1: L31-107 (77 lines), starts `@override`
  - helper 2: L108-123 (16 lines), starts `OutlinedButton.icon(`
- Everything else in the file follows the category A rules: 2 part file(s) after the cut.

### `lib/screens/bursar/detail/bursar_fee_detail_screen.dart`: 205 lines
- Oversize unit `build` L48-168 (121 lines). Widget tree: each large child becomes a private `StatelessWidget` (or a `_buildX` method in an extension part) that receives what it uses.
  - helper 1: L48-124 (77 lines), starts `@override`
  - helper 2: L125-168 (44 lines), starts `const SizedBox(height: 16),`
- Everything else in the file follows the category A rules: 1 part file(s) after the cut.

### `lib/screens/public/public_post_detail_screen.dart`: 204 lines
- Oversize unit `build` L95-202 (108 lines). Widget tree: each large child becomes a private `StatelessWidget` (or a `_buildX` method in an extension part) that receives what it uses.
  - helper 1: L95-165 (71 lines), starts `@override`
  - helper 2: L166-202 (37 lines), starts `Text(`
- Everything else in the file follows the category A rules: 1 part file(s) after the cut.

### `lib/screens/student/start/student_sign_in_view.dart`: 203 lines
- Oversize unit `build` L88-201 (114 lines). Widget tree: each large child becomes a private `StatelessWidget` (or a `_buildX` method in an extension part) that receives what it uses.
  - helper 1: L88-167 (80 lines), starts `@override`
  - helper 2: L168-201 (34 lines), starts `TextButton(`
- Everything else in the file follows the category A rules: 1 part file(s) after the cut.

### `lib/screens/tutor/subject/tutor_subject_screen.dart`: 193 lines
- Oversize unit `build` L48-191 (144 lines). Widget tree: each large child becomes a private `StatelessWidget` (or a `_buildX` method in an extension part) that receives what it uses.
  - helper 1: L48-121 (74 lines), starts `@override`
  - helper 2: L122-191 (70 lines), starts `Expanded(`
- Everything else in the file follows the category A rules: 1 part file(s) after the cut.

### `lib/screens/notices/notification_compose_screen.dart`: 188 lines
- Oversize unit `build` L78-186 (109 lines). Widget tree: each large child becomes a private `StatelessWidget` (or a `_buildX` method in an extension part) that receives what it uses.
  - helper 1: L78-149 (72 lines), starts `@override`
  - helper 2: L150-186 (37 lines), starts `SwitchListTile(`
- Everything else in the file follows the category A rules: 1 part file(s) after the cut.

### `lib/screens/student/settings/student_settings_screen.dart`: 187 lines
- Oversize unit `build` L21-146 (126 lines). Widget tree: each large child becomes a private `StatelessWidget` (or a `_buildX` method in an extension part) that receives what it uses.
  - helper 1: L21-97 (77 lines), starts `@override`
  - helper 2: L98-146 (49 lines), starts `OutlinedButton.icon(`
- Everything else in the file follows the category A rules: 1 part file(s) after the cut.

### `lib/providers/auth_role_resolution.dart`: 184 lines
- Oversize unit `_onAuthStateChanged` L6-132 (127 lines). Statement function: each block becomes a private function with the same body, called in the same order; early `return`s keep their meaning because each helper returns the same type.
  - helper 1: L6-35 (30 lines), starts `Future<void> _onAuthStateChanged(User? user) a`
  - helper 2: L36-132 (97 lines), starts `try {`
- Everything else in the file follows the category A rules: 2 part file(s) after the cut.

### `lib/screens/student/subject/student_subject_screen.dart`: 182 lines
- Oversize unit `build` L59-180 (122 lines). Widget tree: each large child becomes a private `StatelessWidget` (or a `_buildX` method in an extension part) that receives what it uses.
  - helper 1: L59-116 (58 lines), starts `@override`
  - helper 2: L117-180 (64 lines), starts `Expanded(`
- Everything else in the file follows the category A rules: 1 part file(s) after the cut.

### `lib/screens/student/dashboard/student_dashboard_screen.dart`: 181 lines
- Oversize unit `build` L32-178 (147 lines). Widget tree: each large child becomes a private `StatelessWidget` (or a `_buildX` method in an extension part) that receives what it uses.
  - helper 1: L32-111 (80 lines), starts `@override`
  - helper 2: L112-178 (67 lines), starts `Padding(`
- Everything else in the file follows the category A rules: 1 part file(s) after the cut.

### `lib/screens/registrar/student_number/student_number_format_screen.dart`: 179 lines
- Oversize unit `build` L72-177 (106 lines). Widget tree: each large child becomes a private `StatelessWidget` (or a `_buildX` method in an extension part) that receives what it uses.
  - helper 1: L72-136 (65 lines), starts `@override`
  - helper 2: L137-177 (41 lines), starts `TextButton.icon(`
- Everything else in the file follows the category A rules: 1 part file(s) after the cut.

### `lib/screens/registrar/uhpab/uhpab_screen.dart`: 179 lines
- Oversize unit `build` L83-177 (95 lines). Widget tree: each large child becomes a private `StatelessWidget` (or a `_buildX` method in an extension part) that receives what it uses.
  - helper 1: L83-140 (58 lines), starts `@override`
  - helper 2: L141-177 (37 lines), starts `Text('Documents', style: headings),`
- Everything else in the file follows the category A rules: 1 part file(s) after the cut.

### `lib/screens/principal/staff/positions_dialog.dart`: 171 lines
- Oversize unit `build` L45-169 (125 lines). Widget tree: each large child becomes a private `StatelessWidget` (or a `_buildX` method in an extension part) that receives what it uses.
  - helper 1: L45-60 (16 lines), starts `@override`
  - helper 2: L61-134 (74 lines), starts `Flexible(`
  - helper 3: L135-169 (35 lines), starts `Row(`
- Everything else in the file follows the category A rules: 1 part file(s) after the cut.

### `lib/data/repositories/staff_creation.dart`: 165 lines
- Oversize unit `createStaff` L4-147 (144 lines). Cut at the largest repeated child; each cut becomes a named helper in a part file, called from the same place.
- Everything else in the file follows the category A rules: 2 part file(s) after the cut.

### `lib/data/models/timetable_templates.dart`: 164 lines
- Oversize unit `buildTemplate` L57-163 (107 lines). Cut at the largest repeated child; each cut becomes a named helper in a part file, called from the same place.
- Everything else in the file follows the category A rules: 2 part file(s) after the cut.

### `lib/core/router/routes/registrar_routes.dart`: 163 lines
- Oversize unit `registrarRoutes` L32-162 (131 lines). Route table: cut the list into per-feature lists (each a small function returning `List<RouteBase>`) and join them with `...` in the original order.
- Everything else in the file follows the category A rules: 1 part file(s) after the cut.

### `lib/screens/bursar/dashboard/bursar_dashboard_screen.dart`: 162 lines
- Oversize unit `build` L33-160 (128 lines). Widget tree: each large child becomes a private `StatelessWidget` (or a `_buildX` method in an extension part) that receives what it uses.
  - helper 1: L33-105 (73 lines), starts `@override`
  - helper 2: L106-160 (55 lines), starts `Padding(`
- Everything else in the file follows the category A rules: 1 part file(s) after the cut.

### `lib/screens/admin/structure/structure_lists.dart`: 160 lines
- Oversize unit `_buildSubjectList` L6-104 (99 lines). Cut at the largest repeated child; each cut becomes a named helper in a part file, called from the same place.
  - helper 1: L6-85 (80 lines), starts `Widget _buildSubjectList() {`
  - helper 2: L86-104 (19 lines), starts `IconButton(`
- Everything else in the file follows the category A rules: 2 part file(s) after the cut.

### `lib/screens/registrar/reentry/reentry_form.dart`: 153 lines
- Oversize unit `build` L47-151 (105 lines). Widget tree: each large child becomes a private `StatelessWidget` (or a `_buildX` method in an extension part) that receives what it uses.
  - helper 1: L47-126 (80 lines), starts `@override`
  - helper 2: L127-151 (25 lines), starts `TextField(`

### `lib/data/services/deputy_request_executor.dart`: 151 lines
- Oversize unit `apply` L24-140 (117 lines). Cut at the largest repeated child; each cut becomes a named helper in a part file, called from the same place.
- Everything else in the file follows the category A rules: 2 part file(s) after the cut.

### `lib/screens/registrar/signed/signed_document_body.dart`: 143 lines
- Oversize unit `_buildBody` L4-141 (138 lines). Cut at the largest repeated child; each cut becomes a named helper in a part file, called from the same place.
  - helper 1: L4-52 (49 lines), starts `Widget _buildBody(SignedDocument d) {`
  - helper 2: L53-126 (74 lines), starts `Wrap(`
  - helper 3: L127-141 (15 lines), starts `Text(document.title, style: style.titleMedium)`
- Everything else in the file follows the category A rules: 1 part file(s) after the cut.

### `lib/screens/admin/students/student_list.dart`: 141 lines
- Oversize unit `_buildStudentList` L4-139 (136 lines). Cut at the largest repeated child; each cut becomes a named helper in a part file, called from the same place.
  - helper 1: L4-105 (102 lines), starts `Widget _buildStudentList() {`
  - helper 2: L106-139 (34 lines), starts `const PopupMenuItem(value: 'bio', child: Text(`
- Everything else in the file follows the category A rules: 1 part file(s) after the cut.

### `lib/widgets/tutor/tutor_drawer.dart`: 132 lines
- Oversize unit `build` L21-130 (110 lines). Widget tree: each large child becomes a private `StatelessWidget` (or a `_buildX` method in an extension part) that receives what it uses.
  - helper 1: L21-72 (52 lines), starts `@override`
  - helper 2: L73-130 (58 lines), starts `const Text('Tutor', style: TextStyle(color: Co`
- Everything else in the file follows the category A rules: 1 part file(s) after the cut.

### `lib/screens/student/account_inactive/student_account_inactive_screen.dart`: 117 lines
- Oversize unit `build` L15-115 (101 lines). Widget tree: each large child becomes a private `StatelessWidget` (or a `_buildX` method in an extension part) that receives what it uses.
  - helper 1: L15-93 (79 lines), starts `@override`
  - helper 2: L94-115 (22 lines), starts `Text(`

### `lib/core/theme/app_theme.dart`: 108 lines
- Oversize unit `_buildTheme` L14-106 (93 lines). Statement function: each block becomes a private function with the same body, called in the same order; early `return`s keep their meaning because each helper returns the same type.
  - helper 1: L14-30 (17 lines), starts `static ThemeData _buildTheme(Brightness bright`
  - helper 2: L31-106 (76 lines), starts `return ThemeData(`
- Everything else in the file follows the category A rules: 2 part file(s) after the cut.

## Left alone: generated files

These are produced by tools and are not split or edited by hand:

- `firestore.rules` (3,481 lines): built from `firestore/*.rules` by `tool/build_rules.sh`. Only the fragments are split, then the script rebuilds it.
- `worker/package-lock.json`, `rules-tests/package-lock.json`, `pubspec.lock`: written by npm and pub.
- Any `*.g.dart`, `*.freezed.dart` and `firebase_options.dart` (the size check already skips them).

## Progress

Done on branch `refactor-split-files`, each step checked before it was committed:

- Stage 1, rules fragments: `firestore.rules` rebuilds byte-identical.
- Stage 2, worker source: 283 tests pass; every code line accounted for.
- Stage 3 and 4, Dart (models, registrar, repositories, services, director, other screens, providers, widgets, core): Dart analyzer output for `lib` and `test` is identical to the original code, and the only lines added are the closing braces of the new extensions.

How the Dart check works: the Flutter packages are not installed, so the analyzer reports thousands of "missing library" errors. They are the same before and after, so any difference in that list means a split broke something. A member that could not move (a call site could not see the new extension) is left in its class automatically.

Still to do: long methods (Category C), the remaining files that are over 100 lines because of fields and lifecycle methods (Category B), `worker/src/index.js`, `service_account.js`, `fees.js`, and the test files.
