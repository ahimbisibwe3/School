import 'package:flutter_test/flutter_test.dart';
import 'package:configsch_mobile_app/core/constants/user_role.dart';
import 'package:configsch_mobile_app/core/utils/staff_access.dart';
import 'package:configsch_mobile_app/data/models/discipline_case.dart';
import 'package:configsch_mobile_app/data/models/discipline_report.dart';

void main() {
  test('only the Registrar side edits cases', () {
    expect(const StaffAccess(UserRole.registrar).canEditCases, isTrue);
    expect(const StaffAccess(UserRole.principal).canEditCases, isFalse);
    expect(const StaffAccess(UserRole.deputyPrincipal).canEditCases, isFalse);
  });

  DisciplineReport read(String id, [Map<String, dynamic> extra = const {}]) =>
      DisciplineReport.fromMap(id, {
        'studentNumber': 'A/1',
        'date': '2026-12-01',
        'offence': 'Late',
        ...extra,
      });

  test('a verified report becomes an open case the student can see', () {
    final item = read('r', {'action': 'Warned'}).toCase();
    expect(item.id, 'r');
    expect(item.visible, isTrue);
    expect(item.status, CaseStatus.open);
    expect(item.action, 'Warned');
  });

  test('state defaults to pending', () {
    expect(read('r').state, ReportState.pending);
    expect(read('r', {'state': 'ignored'}).state, ReportState.ignored);
  });
}
