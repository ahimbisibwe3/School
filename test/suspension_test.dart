import 'package:flutter_test/flutter_test.dart';
import 'package:school_app/data/models/suspension.dart';

void main() {
  const ok = Suspension(
    reason: 'Fighting',
    days: 5,
    returnDate: '2027-01-12',
    accompaniedBy: 'Both parents',
    bring: 'A letter',
  );

  test('the return date is the days after today', () {
    final back = Suspension.returnOn(DateTime(2027, 1, 7, 15, 30), 5);
    expect(Suspension.dateKey(back), '2027-01-12');
    expect(Suspension.dateKey(DateTime(2027, 3, 4)), '2027-03-04');
  });

  test('the terms are checked', () {
    String? check({
      String reason = 'Fighting',
      int? days = 5,
      String date = '2027-01-12',
      String who = 'Both parents',
      String bring = 'A letter',
    }) =>
        Suspension.check(
          reason: reason,
          days: days,
          returnDate: date,
          accompaniedBy: who,
          bring: bring,
        );
    expect(check(), isNull);
    expect(check(reason: 'x'), isNotNull);
    expect(check(days: 0), isNotNull);
    expect(check(days: null), isNotNull);
    expect(check(days: 366), isNotNull);
    expect(check(date: ''), isNotNull);
    expect(check(date: '12 Jan'), isNotNull);
    expect(check(who: ' '), isNotNull);
    expect(check(bring: 'a' * 501), isNotNull);
  });

  test('it shows to the student up to and including the return date', () {
    expect(ok.isCurrent(DateTime(2027, 1, 12, 23, 59)), isTrue);
    expect(ok.isCurrent(DateTime(2027, 1, 13)), isFalse);
  });

  test('a record without terms reads as none', () {
    expect(Suspension.fromMap(null), isNull);
    final read = Suspension.fromMap({
      'reason': 'Fighting',
      'days': 5,
      'returnDate': '2027-01-12',
      'accompaniedBy': 'Both parents',
      'bring': 'A letter',
    });
    expect(read!.days, 5);
    expect(read.bring, 'A letter');
  });
}
