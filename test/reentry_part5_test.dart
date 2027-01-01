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
  group('the history line of a student leaving', () {
    MovementEntry? leaving(StudentStatus status, {String? letter}) =>
        MovementEntry.leaving(
          status: status,
          personId: 'rec1',
          studentName: 'Mary Achieng',
          fromNumber: 'ADM-JULY26-CN-009',
          fromSet: 15,
          transferLetter: letter,
        );

    test('a termination keeps what the Registrar typed, else a standard line', () {
      MovementEntry? terminate(String? typed) => MovementEntry.leaving(
            status: StudentStatus.courseTerminated,
            personId: 'rec1',
            studentName: 'Mary Achieng',
            fromNumber: 'ADM-JULY26-CN-009',
            terminationReason: typed,
          );
      expect(terminate('  Absent all semester.  ')!.reason, 'Absent all semester.');
      expect(terminate(null)!.reason, 'Terminated by the Registrar.');
      expect(terminate('   ')!.reason, 'Terminated by the Registrar.');
    });

    test('a transfer out gives the UHPAB letter as its reason', () {
      final entry = leaving(StudentStatus.transferredOut, letter: 'U/12/2027')!;
      expect(entry.kind, MovementKind.transferOut);
      expect(entry.reason, 'UHPAB letter U/12/2027');
      expect(entry.toNumber, isNull);
      expect(entry.toMap().containsKey('toNumber'), isFalse);
    });

    test('a termination is by the Registrar', () {
      final entry = leaving(StudentStatus.courseTerminated)!;
      expect(entry.kind, MovementKind.termination);
      expect(entry.reason, isNotEmpty);
    });

    test('no other status has a line', () {
      for (final s in StudentStatus.values) {
        final has = s == StudentStatus.transferredOut ||
            s == StudentStatus.courseTerminated;
        expect(leaving(s) != null, has);
      }
    });
  });
}
