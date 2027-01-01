// ignore_for_file: unused_import
import 'package:flutter_test/flutter_test.dart';
import 'package:school_app/core/constants/academic_structure.dart';
import 'package:school_app/core/constants/track_rules.dart';
import 'package:school_app/data/models/lifecycle_log.dart';
import 'package:school_app/data/models/publish_rules.dart';
import 'package:school_app/data/models/student_status.dart';
import 'package:school_app/data/models/uhpab.dart';
import 'package:school_app/data/models/uhpab_attempt.dart';
import 'package:school_app/data/models/uhpab_registration.dart';

const key = '2026-07-06';

/// A sat paper in the sitting of class [y]/[s].
UhpabAttempt hSat(
  String id,
  double mark, {
  required int y,
  required int s,
  int sitting = 1,
  int attempt = 1,
  bool published = false,
}) {
  final a = UhpabAttempt.sat(
    subjectId: id,
    subjectName: id.toUpperCase(),
    year: 1,
    semester: 1,
    sitting: sitting,
    sittingYear: y,
    sittingSemester: s,
    mark: mark,
    attempt: attempt,
  );
  return published ? a.asPublished() : a;
}

RegisteredPaper hPaper(String id) => RegisteredPaper(
      subjectId: id,
      subjectName: id.toUpperCase(),
      year: 1,
      semester: 1,
      retake: false,
    );

UhpabUnit unit(String id, double mark) => UhpabUnit(
      subjectId: id,
      subjectName: id.toUpperCase(),
      year: 1,
      semester: 1,
      mark: mark,
    );

/// A student registered for [papers] in the sitting of class [y]/[s].
PublishStudent hStudent({
  ProgramType type = ProgramType.certificateNursing,
  StudentStatus status = StudentStatus.active,
  required int y,
  required int s,
  required List<String> papers,
  List<UhpabAttempt> stored = const [],
  List<UhpabUnit> units = const [],
  Set<String> practical = const {},
}) =>
    PublishStudent(
      practicalIds: practical,
      id: 'stu1',
      personId: 'pers1',
      admissionNumber: 'ADM-JULY26-CN-001',
      name: 'Stu One',
      programType: type,
      status: status,
      registration: UhpabRegistration(
        semesterKey: key,
        sittingYear: y,
        sittingSemester: s,
        papers: [for (final p in papers) hPaper(p)],
      ),
      ledger: AttemptsLedger.merge(stored: stored, units: units),
    );
