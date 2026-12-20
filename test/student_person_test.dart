import 'package:flutter_test/flutter_test.dart';
import 'package:configsch_mobile_app/core/constants/academic_structure.dart';
import 'package:configsch_mobile_app/data/models/student_record.dart';
import 'package:configsch_mobile_app/data/models/student_status.dart';

void main() {
  StudentRecord record({String id = 'rec2', String? personId}) => StudentRecord(
        id: id,
        studentNumber: 'ADM-JULY26-CN-024',
        name: 'Mary Achieng',
        programType: ProgramType.certificateNursing,
        year: 1,
        semester: 1,
        status: StudentStatus.active,
        admittedAt: DateTime(2026, 7, 6),
        personId: personId,
      );

  group('the person a record belongs to', () {
    test('is the person ID when there is one', () {
      expect(record(personId: 'rec1').personKey, 'rec1');
    });

    test('is the record itself when none was stored', () {
      expect(record().personKey, 'rec2');
    });

    test('is written with the record, and left out when unset', () {
      expect(record(personId: 'rec1').toFirestore()['personId'], 'rec1');
      expect(record().toFirestore().containsKey('personId'), isFalse);
    });

    test('two records of one person share a key across numbers', () {
      final first = record(id: 'rec1', personId: 'rec1');
      final again = record(id: 'rec2', personId: 'rec1');
      expect(again.personKey, first.personKey);
      expect(again.id, isNot(first.id));
    });
  });
}
