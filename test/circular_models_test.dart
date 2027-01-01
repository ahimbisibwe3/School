// ignore_for_file: unused_import
import 'package:flutter_test/flutter_test.dart';
import 'package:school_app/core/constants/academic_structure.dart';
import 'package:school_app/data/models/circular.dart';
import 'package:school_app/data/models/circular_class.dart';
import 'package:school_app/data/models/circular_dates.dart';

import 'circular_fixtures.dart';

void main() {
  group('CircularClass', () {
    test('totals match the January 2027 circular', () {
      expect(dndYear3().total, 2080000);
      expect(dneYear1().total, 2130000);
      expect(dndYear2().total, 1755000);
    });

    test('the key matches class_tuition', () {
      expect(dneYear1().classKey, 'diplomaExtensionNursing_Y1S2');
      final parsed = CircularClass.parseKey('diplomaDirectNursing_Y3S2')!;
      expect(parsed.type, ProgramType.diplomaDirectNursing);
      expect(parsed.year, 3);
      expect(parsed.semester, 2);
      expect(CircularClass.parseKey('nursing_Y3S2'), isNull);
      expect(CircularClass.parseKey('diplomaDirectNursing_Y4S1'), isNull);
    });

    test('a write carries the line sum as the total', () {
      expect(dneYear1().toMap()['total'], 2130000);
    });

    test('it reads back what it wrote', () {
      final written = dneYear1().toMap();
      final back = CircularClass.fromMap(written);
      expect(back.toMap(), written);
      expect(back.savedTotal, 2130000);
      expect(back.problems, isEmpty);
    });

    test('a different saved total is a problem', () {
      final written = dneYear1().toMap()..['total'] = 1;
      expect(CircularClass.fromMap(written).problems, isNotEmpty);
    });

    test('copying to another class keeps lines and starts a new heading', () {
      final copy = dneYear1().copiedTo(ProgramType.diplomaDirectNursing, 1, 2);
      expect(copy.classKey, 'diplomaDirectNursing_Y1S2');
      expect(copy.total, 2130000);
      expect(copy.label, 'Diploma Direct Entry – Nursing (1:2)');
      expect(copy.requirements.length, 3);
    });
  });
  group('Circular', () {
    final circular = Circular(
      semester: '2027-01',
      title: 'January 2027',
      intro: 'Dear parents',
      closing: 'Thank you',
      payment: const CircularPayment(bankName: 'Test Bank'),
    );

    test('a draft write has no publishedAt and no other status', () {
      final map = circular.toMap();
      expect(map['status'], 'draft');
      expect(map.containsKey('publishedAt'), isFalse);
    });

    test('a copy is a new draft with the same wording', () {
      final published = Circular(
        semester: '2027-01',
        title: 'January 2027',
        status: CircularStatus.published,
        publishedAt: DateTime(2027),
        payment: const CircularPayment(accountNumber: '1'),
      );
      final copy = published.copyAsDraft('2027-09');
      expect(copy.semester, '2027-09');
      expect(copy.isDraft, isTrue);
      expect(copy.publishedAt, isNull);
      expect(copy.payment.accountNumber, '1');
      expect(published.copyAsDraft('2027-09', title: 'September').title,
          'September');
    });

    test('the circular id is date, time, scope and target', () {
      final id = Circular.newId(
          CircularScope.fromKey('student'), 'PN 123', DateTime(2027, 9, 5, 8, 7));
      expect(id, '20270905-0807-student-PN-123');
      expect(Circular.isCircularId(id), isTrue);
      expect(Circular.isCircularId('2027-09'), isFalse);
      expect(Circular.isCircularId('20270905-0807-other-A'), isFalse);
    });

    test('a blank title is a problem', () {
      expect(const Circular(semester: '2027-01', title: ' ').problems,
          isNotEmpty);
    });
  });
}
