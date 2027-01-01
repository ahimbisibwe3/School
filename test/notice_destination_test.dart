import 'package:flutter_test/flutter_test.dart';
import 'package:school_app/core/constants/user_role.dart';
import 'package:school_app/core/router/app_routes.dart';
import 'package:school_app/data/models/notice.dart';
import 'package:school_app/screens/notices/notice_destination.dart';

void main() {
  Notice notice(String type) => Notice(
        id: 'n1',
        toUid: 'bur',
        kind: 'admission_application',
        title: 't',
        body: 'b',
        fromName: 'x',
        createdAt: DateTime(2027),
        ref: (type: type, id: 'a1'),
      );

  test('a new student who needs a fee record leads the Bursar to the fees list', () {
    expect(noticeDestination(notice('new_student_fee'), UserRole.bursar)?.path,
        AppRoutes.bursarFees);
  });

  test('an admission application notice still leads to admissions', () {
    expect(noticeDestination(notice('admission_application'), UserRole.bursar)?.path,
        AppRoutes.bursarAdmissions);
  });
}
