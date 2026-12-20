import 'package:flutter_test/flutter_test.dart';
import 'package:configsch_mobile_app/data/models/circular_view.dart';

Map<String, dynamic> workerJson({Object? dates, Object? balance}) => {
      'circular': {
        'semester': '2027-01',
        'title': 'January 2027',
        'intro': 'Dear parents',
        'closing': 'Thank you',
        'payment': {
          'schoolPay': true,
          'noCash': true,
          'bankName': 'Test Bank',
          'accountName': 'Test School',
          'accountNumber': '0000000000',
        },
        'publishedAt': '2026-12-18T08:00:00Z',
      },
      'student': {
        'name': 'Mary Achieng',
        'programType': 'diplomaExtensionNursing',
        'year': 1,
        'semester': 1,
      },
      'class': {
        'classKey': 'diplomaExtensionNursing_Y1S2',
        'label': 'DNE/DME (1:2)',
        'lines': [
          {'name': 'Tuition', 'amount': 1000000},
          {'name': 'Clinicals', 'amount': 280000},
        ],
        'total': 1280000,
        'plan': {
          'startMinimum': 1250000,
          'instalments': [
            {'amount': 500000, 'due': '2027-03-01'},
          ],
          'clearBy': 'before examinations',
        },
        'requirements': [
          {'id': 'r1', 'name': 'Surgical gloves', 'quantity': '2 boxes'},
        ],
      },
      'dates': dates,
      'balance': balance,
    };

void main() {
  group('CircularView.fromJson', () {
    test('reads the wording, the class block and the payment details', () {
      final view = CircularView.fromJson(workerJson());
      expect(view.semester, '2027-01');
      expect(view.title, 'January 2027');
      expect(view.studentName, 'Mary Achieng');
      expect(view.classKey, 'diplomaExtensionNursing_Y1S2');
      expect(view.classLabel, 'DNE/DME (1:2)');
      expect(view.lines.map((l) => l.name), ['Tuition', 'Clinicals']);
      expect(view.lines.fold<int>(0, (s, l) => s + l.amount), view.total);
      expect(view.plan.startMinimum, 1250000);
      expect(view.plan.instalments.single.due, '2027-03-01');
      expect(view.requirements.single.quantity, '2 boxes');
      expect(view.payment.noCash, isTrue);
      expect(view.payment.accountNumber, '0000000000');
    });

    test('has no reporting date or balance until the school enters them', () {
      final view = CircularView.fromJson(workerJson());
      expect(view.reporting, isNull);
      expect(view.balance, isNull);
    });

    test('reads the reporting date and the balance from before', () {
      final view = CircularView.fromJson(workerJson(
        dates: {
          'reportingDate': '2027-01-15',
          'reportingTime': '17:00',
          'note': 'Two weeks at Butabika',
        },
        balance: {
          'tuitionClear': false,
          'tuitionBehind': 150000,
          'requirementsClear': false,
          'requirementsBehind': [
            {'name': 'Brooms', 'quantity': 2},
          ],
        },
      ));
      expect(view.reporting!.date, '2027-01-15');
      expect(view.reporting!.time, '17:00');
      expect(view.reporting!.note, 'Two weeks at Butabika');
      expect(view.balance!.isClear, isFalse);
      expect(view.balance!.tuitionBehind, 150000);
      expect(view.balance!.requirementsBehind.single.name, 'Brooms');
      expect(view.balance!.requirementsBehind.single.quantity, 2);
    });

    test('a student with nothing behind has a clear balance', () {
      final view = CircularView.fromJson(workerJson(balance: {
        'tuitionClear': true,
        'tuitionBehind': 0,
        'requirementsClear': true,
        'requirementsBehind': <Object>[],
      }));
      expect(view.balance!.isClear, isTrue);
    });
  });
}
