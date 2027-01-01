import 'package:flutter_test/flutter_test.dart';
import 'package:school_app/data/models/student_record.dart';
import 'package:school_app/data/models/student_status.dart';
import 'package:school_app/data/repositories/uhpab_publish_repository.dart';

void main() {
  group('whose marks can still be published', () {
    test('a terminated, archived or transferred-out student cannot', () {
      expect(
        UhpabPublishRepository.unpublishable,
        {
          StudentStatus.courseTerminated,
          StudentStatus.archived,
          StudentStatus.transferredOut,
        },
      );
    });

    test('every other status can, a suspended student included', () {
      for (final s in StudentStatus.values) {
        final blocked = UhpabPublishRepository.unpublishable.contains(s);
        final expectedBlocked = const {
          StudentStatus.courseTerminated,
          StudentStatus.archived,
          StudentStatus.transferredOut,
        }.contains(s);
        expect(blocked, expectedBlocked, reason: s.name);
      }
      expect(
        UhpabPublishRepository.unpublishable.contains(StudentStatus.suspended),
        isFalse,
      );
    });
  });

  group('the details kept when a course is terminated', () {
    test('who, why and the status it came from', () {
      final fields = StudentRecord.archiveFields(
        uid: 'registrar1',
        reason: 'Absent all semester.',
        from: StudentStatus.courseTerminated,
      );
      expect(fields['archivedBy'], 'registrar1');
      expect(fields['archivedReason'], 'Absent all semester.');
      expect(fields['archivedFrom'], 'courseTerminated');
      expect(fields.containsKey('archivedAt'), isTrue);
    });

    test('a reason longer than the rules allow is cut to 500 characters', () {
      final fields = StudentRecord.archiveFields(
        uid: 'r',
        reason: 'x' * 800,
        from: StudentStatus.courseTerminated,
      );
      expect((fields['archivedReason'] as String).length, 500);
    });
  });
}
