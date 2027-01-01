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
  group('the class suggested for a re-entry', () {
    StudentRecord peer(int year, int semester,
            {StudentStatus status = StudentStatus.active,
            ProgramType track = ProgramType.certificateNursing}) =>
        StudentRecord(
          id: 'p$year$semester${status.name}${track.name}',
          admissionNumber: 'X-$year-$semester',
          name: 'Peer',
          programType: track,
          year: year,
          semester: semester,
          status: status,
          admittedAt: DateTime(2026, 7, 6),
          setNumber: 16,
        );

    test('is the class most of the junior set is in', () {
      final pick = ReentryRules.suggestClass(
        from: student(),
        peers: [peer(1, 1), peer(1, 2), peer(1, 2), peer(1, 2)],
      );
      expect((pick.year, pick.semester, pick.fromPeers), (1, 2, true));
    });

    test('is the earlier class on a tie', () {
      final pick = ReentryRules.suggestClass(
        from: student(),
        peers: [peer(1, 2), peer(1, 1)],
      );
      expect((pick.year, pick.semester), (1, 1));
    });

    test('ignores students who are not active or are in another track', () {
      final pick = ReentryRules.suggestClass(
        from: student(),
        peers: [
          peer(1, 1),
          peer(1, 2, status: StudentStatus.pushedBack),
          peer(1, 2, status: StudentStatus.archived),
          peer(1, 2, track: ProgramType.certificateMidwifery),
        ],
      );
      expect((pick.year, pick.semester), (1, 1));
    });

    test('falls back to the class the record was held at', () {
      final pick = ReentryRules.suggestClass(from: student(), peers: const []);
      expect((pick.year, pick.semester, pick.fromPeers), (1, 2, false));
    });

    test('falls back to Year 1, Semester 1 when that class does not exist', () {
      final bad = StudentRecord(
        id: 'r',
        admissionNumber: 'X-9',
        name: 'Odd',
        programType: ProgramType.certificateNursing,
        year: 9,
        semester: 9,
        status: StudentStatus.pushedBack,
        admittedAt: DateTime(2026, 7, 6),
      );
      final pick = ReentryRules.suggestClass(from: bad, peers: const []);
      expect((pick.year, pick.semester), (1, 1));
    });
  });
}
