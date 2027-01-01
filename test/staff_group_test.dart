import 'package:flutter_test/flutter_test.dart';
import 'package:school_app/core/constants/staff_roles.dart';
import 'package:school_app/core/constants/user_role.dart';
import 'package:school_app/data/models/staff_account.dart';
import 'package:school_app/data/models/staff_group.dart';

StaffAccount _member(
  String id,
  UserRole role, [
  List<StaffRole> roles = const [],
]) =>
    StaffAccount(
      id: id,
      name: id,
      email: '$id@school.test',
      role: role,
      status: StaffStatus.active,
      roles: roles,
    );

void main() {
  test('each built-in role has its own tab, the Deputy with the Principal', () {
    expect(StaffGroup.of(_member('d', UserRole.director)), StaffGroup.directors);
    expect(StaffGroup.of(_member('p', UserRole.principal)), StaffGroup.principal);
    expect(
      StaffGroup.of(_member('dp', UserRole.deputyPrincipal)),
      StaffGroup.principal,
    );
    expect(StaffGroup.of(_member('r', UserRole.registrar)), StaffGroup.registrar);
    expect(StaffGroup.of(_member('b', UserRole.bursar)), StaffGroup.bursar);
  });

  test('assistants join their side, tutors their own tab, the rest are other',
      () {
    const m = UserRole.staffMember;
    expect(
      StaffGroup.of(_member('ra', m, [StaffRole.registrarAssistant])),
      StaffGroup.registrar,
    );
    expect(
      StaffGroup.of(_member('ba', m, [StaffRole.bursarAssistant])),
      StaffGroup.bursar,
    );
    expect(StaffGroup.of(_member('t', m, [StaffRole.tutor])), StaffGroup.tutors);
    expect(StaffGroup.of(_member('n', m, [StaffRole.nurse])), StaffGroup.other);
    expect(StaffGroup.of(_member('c', m)), StaffGroup.other);
  });

  test('a tutor who is also an assistant sits with the assistants', () {
    const m = UserRole.staffMember;
    expect(
      StaffGroup.of(_member('x', m, [StaffRole.tutor, StaffRole.bursarAssistant])),
      StaffGroup.bursar,
    );
  });

  test('split gives every group, even an empty one, and keeps the order', () {
    final groups = StaffGroup.split([
      _member('t2', UserRole.staffMember, [StaffRole.tutor]),
      _member('t1', UserRole.staffMember, [StaffRole.tutor]),
      _member('p', UserRole.principal),
    ]);
    expect(groups.keys, StaffGroup.values);
    expect(groups[StaffGroup.tutors]!.map((s) => s.id), ['t2', 't1']);
    expect(groups[StaffGroup.directors], isEmpty);
    expect(groups[StaffGroup.principal]!.single.id, 'p');
  });
}
