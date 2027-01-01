# Suggestion box (complaints): built, awaiting CI

**Decisions (from the user):** the feature is called the **Suggestion box**, open to students and parents for anything, not only complaints. The Principal and Deputy read only their own messages. A Registrar assistant acts for the Registrar only while the Registrar's Auto-verify is on. Three messages a day per person. Replies show as a banner and a **private push** (no text, no names). Students and parents are left out of the notices screen.

**Where it lives:** `worker/src/suggestions.js` (all writes), `firestore/08q_suggestions.rules` (read only, by recipient), `lib/screens/suggestions/` (staff and tutors), `lib/screens/student/suggestions/` (students and parents), `lib/screens/student/dashboard/suggestion_box_tile.dart` (banner and push registration). Tests: `worker/test/suggestions.test.js`, `rules-tests/test/35_suggestion_box.test.js`.

---
# Original plan (kept for reference)

## 1. What the user asked for
A complaints section where **students and parents/guardians** write to the school. **Directors are excluded.** A complainant can send a complaint to the **Registrar, the Principal or the Deputy Principal**, and then to **tutors**. Nobody else can receive one (no Directors, Bursar, assistants or other staff positions).

## 2. Decisions to confirm (my reading of the request)
1. Recipients are exactly four kinds of person: Registrar, Principal, Deputy Principal, and a tutor. The complainant picks **one** recipient per complaint.
2. A tutor can be chosen only if he or she is **active and assigned to that student's class or a subject of it**. A student cannot pick any tutor in the school.
3. A complaint is **confidential to the chosen recipient**. No one else reads it, including the other administrators and Directors. (If you want the Principal and Deputy to see all complaints sent to the administration, say so; it changes the rules.)
4. A parent/guardian complains **about their own child's school life**, through the existing read-only guardian session, and the complaint is marked as from a guardian. The guardian session stays read-only for everything else.
5. The recipient can **reply once or more** and mark it **seen / resolved**. The complainant can **withdraw** it. Nobody edits or deletes a sent complaint.
6. Version 1 is **text only**: title, message, no attachments.

## 3. What exists today that we reuse
- Student and guardian sessions go through the Worker (`student_session.js`), which finds the student from the link, never from the request. Complaints are created the same way.
- `student_questions` is the model: Worker-only creation, daily limit, recipients chosen by the Worker, nothing deleted.
- Notices (`notices`, with `ref` and the new open-the-source taps) tell staff and tutors. Students already get `student_notices` through the Worker.
- Tutor assignments (`tutor_assignments`) say which tutors teach which class.

## 4. Data
`complaints/{id}`, created by the Worker only:
`studentId`, `admissionNumber`, `studentName`, `classLabel`, `fromKind` (student | guardian), `fromName`, `toUid`, `toRole` (registrar | principal | deputyPrincipal | tutor), `subject` (≤100), `body` (≤2000), `status` (open | seen | resolved | withdrawn), `createdAt`, `seenAt`, `resolvedAt`.
`complaints/{id}/replies/{replyId}`: `fromUid` or `fromKind`, `body` (≤2000), `createdAt`. Created by the recipient (rules) or the complainant (Worker).

## 5. Rules (`firestore/08q_complaints.rules`, built into `firestore.rules`)
- **Read:** only the document's `toUid` (active, and still in an allowed role). Not Directors, Bursar, assistants, other staff, or other tutors.
- **Create:** never from the app; Worker only.
- **Update by recipient:** only `status` (open to seen/resolved) and its time stamps. A reply is a new document in `replies` by the recipient.
- **No delete** for anyone. Withdrawn is a status set by the Worker.
- Rules tests: each role (director, bursar, assistant, other tutor, other student) is refused; the chosen registrar, principal, deputy and tutor succeed; a changed recipient or body is refused.

## 6. Worker
- `GET /complaints/recipients`: the people the signed-in student or guardian may choose: active Registrar, Principal, Deputy, and tutors assigned to the student's class. Names and roles only.
- `POST /complaints`: checks the session, the chosen `toUid` against the same list, lengths, and a **daily limit** (for example 3 per complainant); writes the complaint, then a **sensitive notice** (`complaint_received`, `ref: complaint`) and a push with no text in it.
- `GET /complaints` and `GET /complaints/{id}`: the complainant's own, with replies.
- `POST /complaints/{id}/reply` and `/withdraw`: complainant side.
- A recipient reply also writes a `student_notices` entry so the student is told. Guardians are told on their next sign-in (open question 3).
- Worker tests for each refusal: Director or Bursar `toUid`, a tutor of another class, a student of another status, over the limit, a guardian posting for a different student.

## 7. App
- **Student and guardian:** a Complaints entry on the dashboard: list, new complaint (choose recipient, subject, message), detail with replies and Withdraw.
- **Registrar, Principal, Deputy, tutor:** a Complaints inbox (unread first) on their home, detail with Reply, Mark seen / Resolved. Not shown to any other role (route guard plus rules).
- **Notices:** add `complaint_received` and `complaint_reply`; `noticeDestination` opens the complaint directly.
- No Director screen, and the Directors' reports do not count complaints.

## 8. Phases (each ends with tests; CI runs after all)
1. Rules, rules tests, model and repository.
2. Worker: recipients, create, list, limits, notices; Worker tests.
3. Staff and tutor inbox, reply, status; notice destinations.
4. Student and guardian screens, replies, withdraw.
5. Cleanup: copy, empty states, accessibility, run the full test set.

## 9. Open questions
1. Should the Principal and Deputy see each other's complaints, or only their own?
2. A complaint **about** the chosen person (a tutor complaining about himself is impossible, but a student may complain about the Registrar to the Registrar): allow, or require another recipient? I suggest letting the student choose any allowed recipient.
3. How should guardians hear a reply: sign-in banner only, or SMS/email? (The app has no guardian push today.)
4. Do Registrar **assistants** count as "registrars"? I assumed no.
5. Daily limit and retention: 3 a day, kept for the school's normal record period?
