import 'package:flutter_test/flutter_test.dart';
import 'package:configsch_mobile_app/data/models/staff_application.dart';

void main() {
  test('senior titles cannot be applied for, in any case or spacing', () {
    for (final t in [
      'Principal', 'deputy principal', ' Registrar ', 'BURSAR', 'Director',
    ]) {
      expect(StaffApplication.isSeniorTitle(t), isTrue, reason: t);
    }
    for (final t in ['Matron', 'Assistant Bursar', 'Deputy Registrar']) {
      expect(StaffApplication.isSeniorTitle(t), isFalse, reason: t);
    }
  });

  test('a new record has exactly the fields the rules allow', () {
    final record = StaffApplication.toNewRecord(
      name: ' Mary ',
      email: 'm@example.com',
      phone: '0700000000',
      position: 'Matron',
      description: '',
      isOther: false,
    );
    expect(record.keys.toSet(), {
      'name', 'email', 'phone', 'position', 'description', 'isOther',
      'status', 'verified', 'createdAt',
    });
    expect(record['name'], 'Mary');
    expect(record['status'], 'pending');
    expect(record['verified'], false);
  });
}
