part of 'pending_action.dart';

/// Everything an assistant can propose. [wire] is what is stored.
enum PendingType {
  attendanceSave('attendance.save', Senior.registrar, 'Attendance'),
  courseworkDrafts('coursework.drafts', Senior.registrar, 'Coursework drafts'),
  courseworkPublish('coursework.publish', Senior.registrar, 'Publish results'),
  courseworkRecall('coursework.recall', Senior.registrar, 'Recall results'),
  disciplineSave('discipline.save', Senior.registrar, 'Disciplinary case'),
  placementSave('placement.save', Senior.registrar, 'Clinical placement'),
  placementDelete('placement.delete', Senior.registrar, 'Remove placement'),
  uhpabUnitSave('uhpab.unitSave', Senior.registrar, 'UHPAB mark'),
  uhpabUnitDelete('uhpab.unitDelete', Senior.registrar, 'Remove UHPAB mark'),
  uhpabFileSave('uhpab.fileSave', Senior.registrar, 'UHPAB result file'),
  uhpabFileDelete(
    'uhpab.fileDelete',
    Senior.registrar,
    'Delete UHPAB result file',
  ),
  uhpabSittingSave('uhpab.sittingSave', Senior.registrar, 'UHPAB sitting'),
  uhpabSittingCorrect(
    'uhpab.sittingCorrect',
    Senior.registrar,
    'Correct UHPAB mark',
  ),
  uhpabRegistrationSave(
    'uhpab.registrationSave',
    Senior.registrar,
    'UHPAB registration',
  ),
  intakeCreate('intake.create', Senior.registrar, 'Open intake'),
  intakeAdmission('intake.admission', Senior.registrar, 'Intake admission'),
  intakeVerify('intake.verify', Senior.registrar, 'Mark intake verified'),
  intakeSets('intake.sets', Senior.registrar, 'Intake sets'),
  studentAdmit('student.admit', Senior.registrar, 'Register student'),
  studentReenter('student.reenter', Senior.registrar, 'Re-enter student'),
  studentNumberFormat(
    'studentNumber.format',
    Senior.registrar,
    'Student number format',
  ),
  studentStatus('student.status', Senior.registrar, 'Change student status'),
  studentBio('student.bio', Senior.registrar, 'Edit student bio data'),
  studentContactRegistrar(
    'student.contactRegistrar',
    Senior.registrar,
    'Edit student contact details',
  ),
  studentContactBursar(
    'student.contactBursar',
    Senior.bursar,
    'Edit student contact details',
  ),
  disciplineVerify(
    'discipline.verify',
    Senior.registrar,
    'Verify discipline report',
  ),
  tutorAssign('tutor.assign', Senior.registrar, 'Assign tutor to subject'),
  tutorSuspend('tutor.suspend', Senior.registrar, 'Suspend or reactivate tutor'),
  tutorAudit('tutor.audit', Senior.registrar, 'Sign off departed tutor audit'),
  heldHandOver('held.handOver', Senior.registrar, 'Hand over held file'),
  subjectCreate('subject.create', Senior.registrar, 'Add subject'),
  subjectUnits('subject.units', Senior.registrar, 'Add standard subjects'),
  subjectRename('subject.rename', Senior.registrar, 'Rename subject'),
  subjectTopics('subject.topics', Senior.registrar, 'Subject topics'),
  timetableCreate('timetable.create', Senior.registrar, 'New timetable'),
  timetableSave('timetable.save', Senior.registrar, 'Edit timetable'),
  timetableStatus('timetable.status', Senior.registrar, 'Publish timetable'),
  semesterDate('semester.date', Senior.registrar, 'Semester calendar'),
  resultsPublish('results.publish', Senior.registrar, 'Publish UHPAB results'),
  subjectDelete('subject.delete', Senior.registrar, 'Delete subject'),
  timetableDelete('timetable.delete', Senior.registrar, 'Delete timetable'),
  assignmentRemove(
    'assignment.remove',
    Senior.registrar,
    'Remove tutor assignment',
  ),
  disciplineIgnore('discipline.ignore', Senior.registrar, 'Ignore report'),
  feeCreate('fee.create', Senior.bursar, 'Open fee record'),
  feeTuition('fee.tuition', Senior.bursar, 'Change tuition'),
  feePayment('fee.payment', Senior.bursar, 'Record payment'),
  feeAttachStudentNumber('fee.attachStudentNumber', Senior.bursar, 'Attach student number'),
  resultClearance(
    'bursar.resultClearance',
    Senior.bursar,
    'Allow or stop viewing results',
  ),
  circularDraft('circular.draft', Senior.bursar, 'Circular wording'),
  circularClass('circular.class', Senior.bursar, 'Circular class fees'),
  circularClassDelete(
    'circular.classDelete',
    Senior.bursar,
    'Remove circular class',
  ),
  circularCopy('circular.copy', Senior.bursar, 'Copy circular'),
  circularCopyClass('circular.copyClass', Senior.bursar, 'Copy circular class'),
  circularPublish('circular.publish', Senior.bursar, 'Publish circular'),
  circularBalances(
    'circular.balances',
    Senior.bursar,
    'Balances from before',
  ),
  circularReminder(
    'circular.reminder',
    Senior.bursar,
    'Payment reminders',
  ),
  circularReceipts(
    'circular.receipts',
    Senior.bursar,
    'Requirements received',
  ),
  circularIssue('circular.issue', Senior.bursar, 'Give a student his circular'),
  circularCorrect(
    'circular.correct',
    Senior.bursar,
    'Correct a student circular',
  ),
  circularDates('circular.dates', Senior.registrar, 'Circular reporting dates'),
  staffStatus('staff.status', Senior.principal, 'Suspend or reactivate staff'),
  staffDetails('staff.details', Senior.principal, 'Edit staff details'),
  staffRoles('staff.roles', Senior.principal, 'Change staff roles'),
  staffClear('staff.clear', Senior.principal, 'Clear staff record'),
  positionAdd('position.add', Senior.principal, 'Add position'),
  positionRemove('position.remove', Senior.principal, 'Remove position'),
  applicationApprove('application.approve', Senior.principal, 'Approve application'),
  applicationReject('application.reject', Senior.principal, 'Reject application'),
  tutorStatus('tutor.status', Senior.principal, 'Tutor status'),
  tutorReject('tutor.reject', Senior.principal, 'Reject tutor'),
  tutorHoldFiles('tutor.holdFiles', Senior.principal, 'Hold tutor files'),
  tutorClear('tutor.clear', Senior.principal, 'Clear tutor record'),
  postReview('post.review', Senior.principal, 'Review post'),
  postRemove('post.remove', Senior.principal, 'Remove post'),
  postPublish('post.publish', Senior.principal, 'Publish post'),
  registrationSwitch('registration.switch', Senior.principal, 'Self-registration'),
  reportRelease('report.release', Senior.principal, 'Release report');

  final String wire;
  final Senior senior;
  final String label;

  const PendingType(this.wire, this.senior, this.label);

  static PendingType? fromWire(Object? wire) {
    for (final t in values) {
      if (t.wire == wire) return t;
    }
    return null;
  }
}
