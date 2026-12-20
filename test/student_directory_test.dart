import 'package:flutter_test/flutter_test.dart';
import 'package:configsch_mobile_app/core/constants/academic_structure.dart';
import 'package:configsch_mobile_app/core/utils/student_listing.dart';
import 'package:configsch_mobile_app/core/utils/student_search.dart';
import 'package:configsch_mobile_app/data/models/student_contact.dart';
import 'package:configsch_mobile_app/data/models/student_entry.dart';
import 'package:configsch_mobile_app/data/models/student_fee.dart';
import 'package:configsch_mobile_app/data/models/student_record.dart';
import 'package:configsch_mobile_app/data/models/student_status.dart';
import 'package:configsch_mobile_app/data/repositories/fee_repository.dart';

StudentRecord student(
  String number,
  String name,
  ProgramType type, {
  num? set,
  int year = 1,
  int semester = 1,
  StudentStatus status = StudentStatus.active,
}) =>
    StudentRecord(
      id: number,
      studentNumber: number,
      name: name,
      programType: type,
      year: year,
      semester: semester,
      status: status,
      admittedAt: DateTime(2026, 1, 1),
      setNumber: set,
    );

StudentFee fee(
  String payment,
  String number,
  String name,
  ProgramType type, {
  int year = 1,
  int semester = 1,
  int tuition = 1000000,
  int paid = 0,
}) =>
    StudentFee(
      id: StudentFee.idFor(payment, year, semester),
      paymentNumber: payment,
      studentNumber: number,
      name: name,
      programType: type,
      year: year,
      semester: semester,
      tuition: tuition,
      paid: paid,
    );

void main() {
  const cm = ProgramType.certificateMidwifery;
  const cn = ProgramType.certificateNursing;
  const dem = ProgramType.diplomaExtensionMidwifery;

  late List<StudentEntry> entries;

  setUp(() {
    entries = StudentEntry.build(
      students: [
        student('ADM/001', 'Anna Okello', cm, set: 7),
        student('ADM/002', 'Brian Mugisha', cn, set: 7),
        student('ADM/003', 'Carol Namuli', cn, set: 7),
        student('ADM/004', 'David Opio', dem, set: 7),
        student('ADM/005', 'Esther Kato', dem, set: 12, status: StudentStatus.onLeave),
        student('ADM/006', 'Fred Old', cm), // no set
      ],
      fees: [
        fee('PN1', 'ADM/001', 'Anna Okello', cm, paid: 1000000),
        fee('PN1', 'ADM/001', 'Anna Okello', cm, year: 1, semester: 2, paid: 0),
        fee('PN2', 'ADM/002', 'Brian Mugisha', cn, paid: 400000),
        fee('PN3', 'ADM/003', 'Carol Namuli', cn, paid: 1200000), // overpaid
        fee('PN4', 'ADM/004', 'David Opio', dem),
        fee('PN9', '', 'Grace Newcomer', cm, paid: 100000), // no number yet
        fee('PN8', 'ADM/777', 'Hannah Orphan', cn), // no student record
      ],
      contacts: {
        'ADM_001': const StudentContact(phone: '0772111222', email: 'anna@example.com'),
        'PN9': const StudentContact(guardianPhone: '0701999888'),
      },
    );
  });

  StudentEntry named(String name) => entries.firstWhere((e) => e.name == name);

  group('joining students, fees and contacts', () {
    test('nobody disappears: unmatched fee records stay as their own entry', () {
      expect(entries.length, 8);
      expect(named('Hannah Orphan').student, isNull);
      expect(named('Grace Newcomer').studentNumber, '');
      expect(named('Fred Old').fees, isEmpty);
    });

    test('a student carries every semester and the right payment code', () {
      final anna = named('Anna Okello');
      expect(anna.fees.length, 2);
      expect(anna.paymentNumber, 'PN1');
      expect(anna.contact.phone, '0772111222');
    });

    test('contacts found by payment code before a student number exists', () {
      expect(named('Grace Newcomer').contact.guardianPhone, '0701999888');
    });

    test('the default fee is the current semester, else the newest', () {
      expect(named('Anna Okello').currentFee!.semester, 1);
      expect(named('Hannah Orphan').currentFee!.paymentNumber, 'PN8');
      expect(named('Fred Old').currentFee, isNull);
    });
  });

  group('search', () {
    List<String> find(String q) =>
        [for (final e in StudentSearch.filter(entries, q)) e.name];

    test('blank shows everyone', () => expect(find('  ').length, 8));
    test('by name, in any order', () {
      expect(find('okello anna'), ['Anna Okello']);
    });
    test('by payment code', () => expect(find('pn3'), ['Carol Namuli']));
    test('by student number, ignoring punctuation', () {
      expect(find('adm 004'), ['David Opio']);
      expect(find('adm-004'), ['David Opio']);
    });
    test('by phone, email and parent phone', () {
      expect(find('0772111222'), ['Anna Okello']);
      expect(find('anna@example'), ['Anna Okello']);
      expect(find('0701999888'), ['Grace Newcomer']);
    });
    test('by course and set together', () {
      expect(find('nursing set 7'), ['Brian Mugisha', 'Carol Namuli']);
    });
    test('by status words', () {
      expect(find('on leave'), ['Esther Kato']);
      expect(find('balance due'), contains('Brian Mugisha'));
    });
    test('every word must match', () => expect(find('anna brian'), isEmpty));
  });

  group('sorting and balance range', () {
    List<String> names(List<StudentEntry> l) => [for (final e in l) e.name];

    test('by name, both ways', () {
      expect(names(StudentListing.sorted(entries, StudentSort.name)).first,
          'Anna Okello');
      expect(
          names(StudentListing.sorted(entries, StudentSort.name,
                  descending: true))
              .first,
          'Hannah Orphan');
    });

    test('by balance: overpayment is lowest, no-fee students always last', () {
      final up = names(StudentListing.sorted(entries, StudentSort.balance));
      expect(up.first, 'Carol Namuli'); // balance -200000
      expect(up.last, anyOf('Esther Kato', 'Fred Old')); // no fee record
      final down = names(
          StudentListing.sorted(entries, StudentSort.balance, descending: true));
      expect(down.first, anyOf('David Opio', 'Hannah Orphan')); // owe 1,000,000
      expect(down.last, anyOf('Esther Kato', 'Fred Old'));
    });

    test('by tuition status: not paid first, cleared last', () {
      final l = StudentListing.sorted(entries, StudentSort.status);
      expect(l.first.currentFee!.status, FeeStatus.notPaid);
      final withFee = l.where((e) => e.currentFee != null).toList();
      expect(withFee.last.currentFee!.status, FeeStatus.cleared);
    });

    test('balance range includes overpayments', () {
      expect(
        names(StudentListing.inBalanceRange(
            entries, const BalanceRange(max: 0))),
        containsAll(['Anna Okello', 'Carol Namuli']),
      );
      expect(
        names(StudentListing.inBalanceRange(
            entries, const BalanceRange(min: 500000, max: 700000))),
        ['Brian Mugisha'],
      );
    });

    test('status filter', () {
      expect(
        names(StudentListing.withFeeStatus(entries, FeeStatus.cleared)),
        containsAll(['Anna Okello', 'Carol Namuli']),
      );
    });

    test('a chosen semester switches which fee stands for a student', () {
      final sem2 = feeOfSemester(1, 2);
      final shown = StudentListing.withFeeStatus(
          entries, FeeStatus.notPaid, pick: sem2);
      expect(names(shown), ['Anna Okello']);
    });

    test('previous semesters for the drop-down, newest first', () {
      expect(StudentListing.semestersOf(entries),
          [(year: 1, semester: 2), (year: 1, semester: 1)]);
    });
  });

  group('sets and classes', () {
    test('one set holds both classes of that series', () {
      final groups = StudentListing.groupBySets(entries);
      final cert7 = groups.firstWhere((g) =>
          g.key.series == ProgramSeries.certificate && g.key.setNumber == 7);
      expect(cert7.classes.keys, [cm, cn]);
      expect(cert7.count, 3);
    });

    test('the same set number in another series is a different set', () {
      final groups = StudentListing.groupBySets(entries);
      final labels = [for (final g in groups) g.key.label];
      expect(labels, contains('Diploma Extension · Set 7'));
      expect(labels, contains('Diploma Extension · Set 12'));
      expect(labels, contains('Certificate · No set'));
    });

    test('newest set first inside a series; no-set group after the sets', () {
      final groups = StudentListing.groupBySets(entries);
      final ext = groups
          .where((g) => g.key.series == ProgramSeries.diplomaExtension)
          .map((g) => g.key.setNumber)
          .toList();
      expect(ext, [12, 7]);
      final cert = groups
          .where((g) => g.key.series == ProgramSeries.certificate)
          .map((g) => g.key.setNumber)
          .toList();
      expect(cert.last, isNull);
    });

    test('a pushed-back set reads 15.5', () {
      expect(SetKey.numberText(15.5), '15.5');
      expect(SetKey.numberText(15), '15');
    });

    test('what a set owes ignores overpayments', () {
      final cert7 = StudentListing.groupBySets(entries).firstWhere((g) =>
          g.key.series == ProgramSeries.certificate && g.key.setNumber == 7);
      // Brian owes 600,000; Carol's overpayment does not reduce it.
      expect(cert7.owed(), 600000);
      expect(cert7.notCleared(), 1);
    });
  });

  group('the Registrar sees a status badge without amounts', () {
    test('status comes from the summary when there are no fee records', () {
      final view = StudentEntry.build(
        students: [student('ADM/001', 'Anna Okello', cm, set: 7)],
        fees: const [],
        contacts: const {},
        feeStatuses: {
          'ADM_001': const FeeSummary(
            statuses: {'Y1S1': 'partlyPaid', 'Y1S2': 'notPaid'},
          ),
        },
      ).single;
      expect(view.fees, isEmpty);
      expect(view.currentFeeStatus, FeeStatus.partlyPaid);
      expect(StudentSearch.matches(view, 'balance due'), isTrue);
      expect(
        StudentListing.withFeeStatus([view], FeeStatus.partlyPaid),
        [view],
      );
      expect(StudentListing.withFeeStatus([view], FeeStatus.cleared), isEmpty);
    });

    test('keys of the summary: bio key of the number, else payment code', () {
      final summary = FeeStatusSync.summaries([
        fee('PN1', 'ADM/001', 'Anna', cm, paid: 1000000),
        fee('PN1', 'ADM/001', 'Anna', cm, year: 1, semester: 2),
        fee('PN9', '', 'Grace', cm, paid: 1),
      ]);
      expect(summary['ADM_001']!.statuses, {'Y1S1': 'cleared', 'Y1S2': 'notPaid'});
      expect(summary['PN9']!.statuses, {'Y1S1': 'partlyPaid'});
      expect(FeeStatusSync.paymentOfFeeId('PN12345_Y1S2'), 'PN12345');
    });
  });

  group('contact changes', () {
    test('lists only what changed', () {
      const before = StudentContact(phone: '0772', email: 'a@b.c');
      const after = StudentContact(phone: '0701', email: 'a@b.c');
      expect(after.changesFrom(before), ['Phone: 0772 → 0701']);
      expect(after.changesFrom(after), isEmpty);
    });
  });
}
