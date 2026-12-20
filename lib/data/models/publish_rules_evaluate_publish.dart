part of 'publish_rules.dart';

/// Applies the rules that run on publish to one student: papers registered
/// with no result become missed; a third failed attempt at a paper ends the
/// course; in the final semester everything passed completes the course and
/// anything else is a retake; at the gate semester any retake is a pushback;
/// before it three papers failed or missed in the semester are. After the gate
/// nobody is pushed back, only given retakes. Only an enrolled student's
/// status changes.
PublishOutcome evaluatePublish(PublishStudent student) {
  final registration = student.registration;
  final year = registration.sittingYear;
  final semester = registration.sittingSemester;
  final registered = {for (final p in registration.papers) p.subjectId};
  bool isThisSitting(UhpabAttempt a) =>
      !a.legacy &&
      a.sittingYear == year &&
      a.sittingSemester == semester &&
      registered.contains(a.subjectId);

  final missed = [
    for (final p in registration.papers)
      if (!student.ledger.recordedFor(p.subjectId, year, semester))
        UhpabAttempt.missed(
          subjectId: p.subjectId,
          subjectName: p.subjectName,
          year: p.year,
          semester: p.semester,
          sitting: student.ledger.nextSitting(p.subjectId),
          sittingYear: year,
          sittingSemester: semester,
        ).asPublished(),
  ];
  final toPublish = [
    for (final a in student.ledger.attempts)
      if (isThisSitting(a) && !a.published) a,
  ];

  final after = student.ledger.withAdded(missed);
  final sat = after.attempts.where(isThisSitting).toList();
  final failed = sat.where((a) => a.outcome != SittingOutcome.pass).length;
  final thirdFails = [
    for (final a in sat)
      if (a.outcome == SittingOutcome.fail && after.exhausted(a.subjectId))
        a.subjectName,
  ];
  final carried = after.carried();
  final carriedNames = carried.map((a) => a.subjectName).join(', ');

  final type = student.programType;
  final place = placeNumber(type, year, semester);
  final gate = kGateSemester[type]!;
  final gatePlace = placeNumber(type, gate.year, gate.semester);
  final last = finalSemesterOf(type);

  var change = PublishChange.none;
  String? reason;
  if (thirdFails.isNotEmpty) {
    change = PublishChange.termination;
    reason = 'Failed ${thirdFails.join(', ')} for the third time.';
  } else if (year == last.year && semester == last.semester) {
    if (carried.isEmpty) {
      change = PublishChange.completed;
      reason = 'Passed every paper in the final semester.';
    } else {
      change = PublishChange.retake;
      reason = 'Final semester: still to pass $carriedNames.';
    }
  } else if (place == gatePlace && carried.isNotEmpty) {
    change = PublishChange.pushback;
    reason = 'Gate semester (Year ${gate.year}, Semester ${gate.semester}): '
        'a retake is a pushback. Still to pass $carriedNames.';
  } else if (place < gatePlace && failed >= kPushbackPapers) {
    change = PublishChange.pushback;
    reason = '$failed papers failed or missed in the semester '
        '($kPushbackPapers pushes a student back).';
  }

  // Only an enrolled student changes, and only to a status they do not have.
  if (!student.status.isEnrolled || change.status == student.status) {
    change = PublishChange.none;
    reason = null;
  }

  return PublishOutcome(
    student: student,
    missed: missed,
    toPublish: toPublish,
    change: change,
    reason: reason,
    retakesCarried: carried.length,
  );
}
