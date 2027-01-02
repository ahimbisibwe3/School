# Handoff (2 January 2027)

## How the owner works
- Push straight to `main` with `[skip ci]` in the commit message. A build is run only after several edits.
- After triggering a build, stop; the owner reports the result (unless asked to poll).
- Ask when something is unclear. Do not run deploys without the owner's go-ahead.
- No Flutter SDK or Firestore emulator in the agent sandbox: Dart and rules are checked by CI only.
- `firestore.rules` is generated: edit `firestore/*.rules`, run `bash tool/build_rules.sh`.

## State
- CI green on 0ba7559 (ksnm arm64, artifact `ksnm-apks`); Deploy Firebase succeeded on it, so the
  rules are live. The Worker was not deployed in that step. Lines below about "not yet built" are older.
- Last green CI on `main`: d7c8733. NOT yet built: e454ef7 (reports/blocking), 9fafd26 (reminders),
  6dbbc5d (timetable subject ids and times), 106f68f (Next up card).
- Rules tests for `rules-tests/test/50_reminders.test.js` have never run.
- Worker tests: 416 passed at 9fafd26 (`cd worker && npm test`).
- The Windows workflow failed on d7c8733 (not investigated).
- `DEPLOY_SCHOOL` = ksnm. `feature/verify-terminate` is already in `main` (21eafd7) and can be deleted.

## Needs deploying (after a green build)
- Firestore rules: new `reminders` collection.
- Worker: 30-day staff self-recovery (if not already deployed), reminders job and its
  `*/5 * * * *` cron, erasure of reminders and blocked lists. Last Worker deploy this agent ran: beac0c4.

## Security fixes (2 January 2027, not yet built or deployed)
- Release the new app build, the Worker and the Firestore rules together: the old app cannot
  sign students in by username or admission number with the new Worker, nor suspend anyone
  under the new rules.
- Rules and Dart changes have not been run or compiled. Worker tests: 420 passed.
- Topic pushes now say only "New notice": lesson pushes that should name the lesson must go to
  device tokens, not topics.
- Left as is by the owner: the Bursar side can read whole student records.
- Open: Registrar assistants can save interview scores with Auto-verify off; a student's extra
  email is not looked up at sign-in; low-severity audit items (subject and content metadata
  visible across programmes, downloads of unlisted files, Trash can forge a discipline report,
  reinstatement restores roles, termination history can be deleted, Directors read tutor
  assignments, debug signing fallback in release builds).

## Feature: timetable reminders (built; ksnm arm64 build green)
Owner's decisions: on by default and can be turned off; each user chooses how early; students,
parents and the concerned tutor; Registrar picks subjects in the grid; only the Registrar cancels
or moves lessons.

Done
- Class timetable cells keep `subjectId` (`u`); first-column boxes keep start/end minutes (`F`, `T`).
- `lib/core/utils/next_lesson.dart`, `lib/widgets/common/next_up_card.dart` (student and tutor homes).

Decision (2 January 2027, approved by the owner): each phone sets its own alarms from the
published timetable instead of the Worker sending lesson pushes (the free Cloudflare plan allows
50 outgoing calls per run). A moved or cancelled lesson reaches a phone when the app is next opened.

Built (compiles, Flutter and rules tests pass in CI; not yet tried on a phone)
- `lib/core/utils/lesson_alarm_plan.dart` plans the next 7 days of alarms (lessons, exams,
  activities; holidays skip lessons); `test/lesson_alarm_plan_test.dart`.
- `lib/data/services/lesson_alarm_service.dart` (flutter_local_notifications, inexact alarms,
  Android only), `reminder_sync.dart`, wired into `NextUpCard` (it re-plans whenever the welcome
  screen loads or the settings change). Sign-out clears every alarm.
- Settings: `lib/widgets/device/reminder_settings_tile.dart` in the student (and parent) and tutor
  settings: switches for lessons, exams, activities; lead time 5, 10, 15, 30 or 60 minutes. On by
  default, kept on the phone (`reminder_settings.dart`).
- Dated exams, activities and holidays: `calendar_events` collection (`firestore/08t_calendar_events.rules`,
  `rules-tests/test/51_calendar_events.test.js`, never run), `CalendarEventsCard` on the Registrar's
  Semester calendar screen. Next up and alarms skip holidays.
- Android: `RECEIVE_BOOT_COMPLETED`, the plugin's two receivers, core library desugaring,
  `proguard-rules.pro`.

Remaining
1. In-app notices only for changes (a moved or cancelled lesson): not built. Alarms already
   follow the published timetable, so a change reaches phones on next open.
2. Events are whole-school by audience (everyone, students, staff); no per-class targeting.
3. Registrar assistants need Auto-verify on to add events (no pending-action type for them).
4. Exact alarm times (needs `USE_EXACT_ALARM`, restricted by Google Play) are not used, so an
   alarm can be a few minutes late.
5. If the build fails on `flutter_local_notifications`, check the version: the code is written for
   18.x (`uiLocalNotificationDateInterpretation` is required there and gone in 19).

## Owner's checks still open
- Existing class timetables: tap subjects again and set row times, then publish.
- Have the school check the privacy pages' wording.
