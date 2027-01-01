import 'package:flutter_test/flutter_test.dart';
import 'package:school_app/core/constants/staff_roles.dart';
import 'package:school_app/screens/principal/staff/application_dialogs.dart';

void main() {
  test('assistant titles suggest the matching role; others suggest none', () {
    expect(suggestedRolesFor('Assistant Bursar'), {StaffRole.bursarAssistant});
    expect(suggestedRolesFor('Deputy Registrar'),
        {StaffRole.registrarAssistant});
    expect(suggestedRolesFor('Matron'), isEmpty);
    expect(suggestedRolesFor('Bursar'), isEmpty);
    expect(suggestedRolesFor('Assistant Cook'), isEmpty);
  });

  test('only an assistant or deputy to a defined position is offered a role',
      () {
    expect(offeredRolesFor('Deputy Registrar'), {StaffRole.registrarAssistant});
    expect(offeredRolesFor('Assistant Bursar'), {StaffRole.bursarAssistant});
    expect(offeredRolesFor('Nurse'), {StaffRole.nurse});
    expect(offeredRolesFor('School Nurse'), {StaffRole.nurse});
    for (final title in ['Security guard', 'Chaplain', 'Askari', 'Accountant',
        'Librarian', 'Registrar', 'Bursar']) {
      expect(offeredRolesFor(title), isEmpty, reason: title);
    }
  });
}
