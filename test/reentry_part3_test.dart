// ignore_for_file: unused_import
import 'package:flutter_test/flutter_test.dart';
import 'package:school_app/core/constants/academic_structure.dart';
import 'package:school_app/data/models/intake.dart';
import 'package:school_app/data/models/reentry.dart';
import 'package:school_app/data/models/student_record.dart';
import 'package:school_app/data/models/student_status.dart';

void main() {
  StudentRecord student({
    StudentStatus status = StudentStatus.pushedBack,
    num? set = 15,
    ProgramType track = ProgramType.certificateNursing,
  }) =>
      StudentRecord(
        id: 'rec1',
        admissionNumber: 'ADM-JULY26-CN-009',
        name: 'Mary Achieng',
        programType: track,
        year: 1,
        semester: 2,
        status: status,
        admittedAt: DateTime(2026, 7, 6),
        setNumber: set,
      );
  group('the links on a re-entered record', () {
    test('are stored when set and left out when not', () {
      final base = student();
      expect(base.toFirestore().containsKey('reentryOf'), isFalse);
      final moved = StudentRecord(
        id: 'rec1',
        admissionNumber: base.admissionNumber,
        name: base.name,
        programType: base.programType,
        year: 1,
        semester: 1,
        status: StudentStatus.archived,
        admittedAt: base.admittedAt,
        movedTo: 'ADM-JAN27-CN-004',
        movedToId: 'rec2',
        reentryOf: 'rec0',
      );
      expect(moved.toFirestore()['movedTo'], 'ADM-JAN27-CN-004');
      expect(moved.toFirestore()['movedToId'], 'rec2');
      expect(base.toFirestore().containsKey('movedToId'), isFalse);
      expect(moved.toFirestore()['reentryOf'], 'rec0');
    });
  });
}
