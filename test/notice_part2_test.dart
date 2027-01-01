// ignore_for_file: unused_import
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:school_app/data/models/notice.dart';

void main() {
  group('approval notice kinds', () {
    test('are labelled for the bell', () {
      expect(NoticeKind.labelFor('approval_request'), 'Approval waiting');
      expect(
        NoticeKind.labelFor('staff_application'),
        'Staff application',
      );
    });
  });
}
