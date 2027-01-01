import 'package:flutter_test/flutter_test.dart';
import 'package:school_app/core/constants/staff_roles.dart';
import 'package:school_app/screens/principal/staff/application_dialogs.dart';

void main() {
  test('a tutor is approved with the Tutor role', () {
    expect(offeredRolesFor('Tutor'), {StaffRole.tutor});
    expect(offeredRolesFor('  tutor '), {StaffRole.tutor});
  });

  test('other titles are unchanged', () {
    expect(offeredRolesFor('Nurse'), {StaffRole.nurse});
    expect(offeredRolesFor('Registrar assistant'), {StaffRole.registrarAssistant});
    expect(offeredRolesFor('Librarian'), <StaffRole>{});
  });
}
