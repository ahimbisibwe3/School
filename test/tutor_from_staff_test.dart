import 'package:flutter_test/flutter_test.dart';
import 'package:school_app/core/constants/staff_roles.dart';
import 'package:school_app/core/constants/user_role.dart';
import 'package:school_app/data/models/staff_account.dart';
import 'package:school_app/data/models/tutor_account.dart';

StaffAccount member({
  StaffStatus status = StaffStatus.active,
  List<StaffRole> roles = const [StaffRole.tutor],
  UserRole role = UserRole.staffMember,
}) =>
    StaffAccount(
      id: 'u1',
      name: 'Tess',
      email: 't@example.com',
      phone: '0700',
      role: role,
      status: status,
      createdAt: DateTime(2026, 3, 1),
      position: 'Tutor',
      roles: roles,
    );

void main() {
  test('a member whose only role is Tutor signs in as a tutor', () {
    expect(member().isTutorOnly, isTrue);
  });

  test('Tutor beside another role, or no role, or a built-in role, does not', () {
    expect(member(roles: [StaffRole.tutor, StaffRole.nurse]).isTutorOnly,
        isFalse);
    expect(member(roles: const []).isTutorOnly, isFalse);
    expect(member(roles: [StaffRole.nurse]).isTutorOnly, isFalse);
    expect(member(role: UserRole.registrar).isTutorOnly, isFalse);
  });

  test('the tutor account carries the staff record and its status', () {
    final t = TutorAccount.fromStaff(member());
    expect(t.id, 'u1');
    expect(t.name, 'Tess');
    expect(t.phone, '0700');
    expect(t.status, AccountStatus.active);
    expect(t.isActive, isTrue);
    expect(t.registeredAt, DateTime(2026, 3, 1));
    expect(TutorAccount.fromStaff(member(status: StaffStatus.suspended)).status,
        AccountStatus.suspended);
    expect(
        TutorAccount.fromStaff(member(status: StaffStatus.terminated)).isActive,
        isFalse);
  });

  test('a departed tutor\'s audit sign-off comes with the staff record', () {
    final staff = StaffAccount(
      id: 'u2',
      name: 'Gone',
      email: 'g@example.com',
      role: UserRole.staffMember,
      status: StaffStatus.terminated,
      roles: const [StaffRole.tutor],
      auditReviewedAt: DateTime(2026, 5, 2),
      auditNote: 'Checked',
    );
    final t = TutorAccount.fromStaff(staff);
    expect(t.isAuditReviewed, isTrue);
    expect(t.auditNote, 'Checked');
    expect(TutorAccount.fromStaff(member()).isAuditReviewed, isFalse);
  });
}
