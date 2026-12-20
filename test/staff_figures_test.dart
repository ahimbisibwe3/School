import 'package:flutter_test/flutter_test.dart';
import 'package:configsch_mobile_app/core/constants/user_role.dart';
import 'package:configsch_mobile_app/data/models/staff_account.dart';
import 'package:configsch_mobile_app/data/models/staff_figures.dart';
import 'package:configsch_mobile_app/data/models/tutor_account.dart';

StaffAccount _staff(String id, UserRole role, StaffStatus status) =>
    StaffAccount(
      id: id,
      name: 'Person $id',
      email: '$id@example.com',
      role: role,
      status: status,
    );

TutorAccount _tutor(String id, AccountStatus status) => TutorAccount(
      id: id,
      name: 'Tutor $id',
      email: '$id@example.com',
      status: status,
      registeredAt: DateTime(2026, 8, 1),
    );

void main() {
  test('counts staff and tutors by status, leaving Directors out', () {
    final f = StaffFigures.figures(
      staff: [
        _staff('d', UserRole.director, StaffStatus.active),
        _staff('p', UserRole.principal, StaffStatus.active),
        _staff('r', UserRole.registrar, StaffStatus.active),
        _staff('b', UserRole.bursar, StaffStatus.suspended),
        _staff('s1', UserRole.staffMember, StaffStatus.active),
        _staff('s2', UserRole.staffMember, StaffStatus.terminated),
      ],
      tutors: [
        _tutor('t1', AccountStatus.active),
        _tutor('t2', AccountStatus.active),
        _tutor('t3', AccountStatus.terminated),
      ],
    );
    expect(f['Staff active (now)'], 3);
    expect(f['Staff suspended (now)'], 1);
    expect(f['Staff terminated (now)'], 1);
    expect(f['Registrars active (now)'], 1);
    expect(f['Bursars active (now)'], 0);
    expect(f['Other staff active (now)'], 1);
    expect(f['Tutors active (now)'], 2);
    expect(f['Tutors suspended (now)'], 0);
    expect(f['Tutors terminated (now)'], 1);
  });

  test('has no names or emails among its keys', () {
    final f = StaffFigures.figures(
      staff: [_staff('x', UserRole.registrar, StaffStatus.active)],
      tutors: const [],
    );
    expect(f.keys.any((k) => k.contains('Person') || k.contains('@')), isFalse);
  });
}
