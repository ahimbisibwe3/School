# Handoff (2 January 2027)

## How the owner works
- Push straight to `main` with `[skip ci]` in the commit message. A build is run only after several edits.
- After triggering a build, stop; the owner reports the result (unless asked to poll).
- Ask when something is unclear. Do not run deploys without the owner's go-ahead.
- No Flutter SDK or Firestore emulator in the agent sandbox: Dart and rules are checked by CI only.
- `firestore.rules` is generated: edit `firestore/*.rules`, run `bash tool/build_rules.sh`.

## State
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

## Feature in progress: timetable reminders
Owner's decisions: on by default and can be turned off; each user chooses how early; students,
parents and the concerned tutor; Registrar picks subjects in the grid; only the Registrar cancels
or moves lessons.

Done
- Class timetable cells keep `subjectId` (`u`); first-column boxes keep start/end minutes (`F`, `T`).
- `lib/core/utils/next_lesson.dart`, `lib/widgets/common/next_up_card.dart` (student and tutor homes).

Remaining
1. Push notifications for lessons. Suggested: extend the Worker's 5-minute job
   (`worker/src/reminders_job.js`), East Africa Time (UTC+3), send to class FCM topics
   (see `lib/data/services/student_topics.dart`) and to tutors' tokens (`tutor_assignments`,
   `notification_devices`). A user-chosen lead time needs a topic per lead time or per-device sends.
   Send each lesson once; mind the Worker's subrequest limit.
2. Phones must register for push (today staff/tutor homes, suggestion box and timed reminders do).
3. Settings: lead time; switches for lessons, exams, activities.
4. Dated exams and calendar activities (timetable grids are free text, so they need real date,
   time and audience fields); skip holidays in Next up and notifications.
5. In-app notices only for changes (a moved or cancelled lesson), not for every lesson.

## Owner's checks still open
- Existing class timetables: tap subjects again and set row times, then publish.
- Have the school check the privacy pages' wording.
