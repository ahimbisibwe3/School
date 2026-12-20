import 'package:flutter_test/flutter_test.dart';
import 'package:configsch_mobile_app/core/constants/staff_roles.dart';
import 'package:configsch_mobile_app/screens/principal/staff/application_dialogs.dart';

void main() {
  test('assistant titles suggest the matching role; others suggest none', () {
    expect(suggestedRolesFor('Assistant Bursar'), {StaffRole.bursarAssistant});
    expect(suggestedRolesFor('Deputy Registrar'),
        {StaffRole.registrarAssistant});
    expect(suggestedRolesFor('Matron'), isEmpty);
    expect(suggestedRolesFor('Bursar'), isEmpty);
    expect(suggestedRolesFor('Assistant Cook'), isEmpty);
  });
}
