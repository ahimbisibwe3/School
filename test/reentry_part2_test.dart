// ignore_for_file: unused_import
import 'package:flutter_test/flutter_test.dart';
import 'package:school_app/core/constants/academic_structure.dart';
import 'package:school_app/data/models/intake.dart';
import 'package:school_app/data/models/reentry.dart';
import 'package:school_app/data/models/student_record.dart';
import 'package:school_app/data/models/student_status.dart';

void main() {
  group('the movement history', () {
    const entry = MovementEntry(
      kind: MovementKind.pushback,
      personId: 'rec1',
      studentName: 'Mary Achieng',
      fromNumber: 'ADM-JULY26-CN-009',
      toNumber: 'ADM-JAN27-CN-004',
      fromSet: 15,
      toSet: 15.5,
      toYear: 1,
      toSemester: 1,
      reason: '3 papers failed.',
    );

    test('survives being stored and read back', () {
      final back = MovementEntry.fromMap(entry.toMap());
      expect(back?.kind, MovementKind.pushback);
      expect(back?.toNumber, 'ADM-JAN27-CN-004');
      expect(back?.toSet, 15.5);
      expect(back?.reason, '3 papers failed.');
    });

    test('reads one line for a transcript', () {
      expect(
        entry.historyLine,
        'Pushed back and re-entered: ADM-JULY26-CN-009 to ADM-JAN27-CN-004, '
        'Set 15.5 (3 papers failed.)',
      );
    });

    test('a transfer out has no new number', () {
      const out = MovementEntry(
        kind: MovementKind.transferOut,
        personId: 'rec1',
        studentName: 'Mary Achieng',
        fromNumber: 'ADM-JULY26-CN-009',
        reason: 'UHPAB letter U/12/2027',
      );
      expect(out.toMap().containsKey('toNumber'), isFalse);
      expect(out.summary, 'Transferred out: ADM-JULY26-CN-009');
    });

    test('an unknown kind is dropped, not guessed', () {
      expect(MovementEntry.fromMap({'kind': 'promotion'}), isNull);
    });
  });
}
