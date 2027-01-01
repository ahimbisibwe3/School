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
import 'publish_rules_helpers.dart';

void main() {
  group('track data', () {
    test('every track has a gate before its final semester', () {
      for (final type in ProgramType.values) {
        final gate = kGateSemester[type]!;
        final last = finalSemesterOf(type);
        expect(
          placeNumber(type, gate.year, gate.semester) <
              placeNumber(type, last.year, last.semester),
          isTrue,
        );
      }
    });

    test('gates and final semesters as agreed', () {
      expect(kGateSemester[ProgramType.certificateNursing],
          (year: 2, semester: 2));
      expect(kGateSemester[ProgramType.diplomaDirectMidwifery],
          (year: 3, semester: 1));
      expect(kGateSemester[ProgramType.diplomaExtensionNursing],
          (year: 1, semester: 2));
      expect(finalSemesterOf(ProgramType.certificateMidwifery),
          (year: 3, semester: 1));
      expect(finalSemesterOf(ProgramType.diplomaDirectNursing),
          (year: 3, semester: 2));
      expect(finalSemesterOf(ProgramType.diplomaExtensionMidwifery),
          (year: 2, semester: 1));
    });

    test('places count every semester', () {
      expect(placeNumber(ProgramType.certificateNursing, 1, 1), 1);
      expect(placeNumber(ProgramType.certificateNursing, 2, 2), 4);
      expect(placeNumber(ProgramType.certificateNursing, 3, 1), 5);
      expect(placeNumber(ProgramType.diplomaExtensionNursing, 2, 1), 3);
    });
  });
}
