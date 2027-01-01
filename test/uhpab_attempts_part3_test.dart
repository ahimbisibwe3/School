// ignore_for_file: unused_import
import 'package:flutter_test/flutter_test.dart';
import 'package:school_app/data/models/uhpab.dart';
import 'package:school_app/data/models/uhpab_attempt.dart';
import 'package:school_app/data/models/uhpab_registration.dart';
import 'uhpab_attempts_helpers.dart';

void main() {
  group('UhpabRegistration', () {
    final ledger = AttemptsLedger.merge(
      stored: [],
      units: [unit('old', 40), unit('done', 80)],
    );
    const current = [
      PaperRef(id: 'c1', name: 'Zeta', year: 2, semester: 1),
      PaperRef(id: 'c2', name: 'Alpha', year: 2, semester: 1),
      PaperRef(id: 'done', name: 'DONE', year: 2, semester: 1),
    ];

    test('pre-fills the class papers, then the carried retakes', () {
      final c = UhpabRegistration.candidates(current: current, ledger: ledger);
      // A paper already passed is left off.
      expect(c.map((p) => p.subjectId), ['c2', 'c1', 'old']);
      expect(c.first.retake, isFalse);
      expect(c.last.retake, isTrue);
    });

    test('a paper out of attempts is not offered', () {
      final spent = AttemptsLedger.merge(stored: [
        hSat('c1', 1, 1, 10),
        hSat('c1', 2, 2, 10),
        hSat('c1', 3, 3, 10),
      ]);
      final c = UhpabRegistration.candidates(current: current, ledger: spent);
      expect(c.map((p) => p.subjectId), ['c2', 'done']);
    });

    test('is for one semester and one class and survives a round trip', () {
      final reg = UhpabRegistration(
        semesterKey: '2027-01-11',
        sittingYear: 2,
        sittingSemester: 1,
        papers: UhpabRegistration.candidates(
          current: current,
          ledger: ledger,
        ),
      );
      final back = UhpabRegistration.fromRecord(
        {'admissionNumber': 'X', ...reg.toMap()},
      )!;
      expect(back.semesterKey, '2027-01-11');
      expect(back.isFor(2, 1), isTrue);
      expect(back.isFor(2, 2), isFalse);
      expect(back.has('old'), isTrue);
      expect(back.has('other'), isFalse);
      expect(back.papers, hasLength(3));
    });

    test('nothing stored means no registration', () {
      expect(UhpabRegistration.fromRecord(null), isNull);
    });
  });
}
