import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:configsch_mobile_app/data/models/notice.dart';

void main() {
  group('Notice.fromMap', () {
    final sent = DateTime(2026, 11, 30, 9, 30);

    test('reads an unread notice', () {
      final n = Notice.fromMap('n1', {
        'toUid': 'u1',
        'kind': 'discipline_outcome',
        'title': 'Case verified',
        'body': 'The committee verified the case.',
        'fromName': 'Registrar',
        'createdAt': Timestamp.fromDate(sent),
        'readAt': null,
      });
      expect(n.id, 'n1');
      expect(n.isRead, isFalse);
      expect(n.createdAt, sent);
      expect(n.kindLabel, 'Discipline outcome');
      expect(n.ref, isNull);
    });

    test('reads a read notice with a reference', () {
      final n = Notice.fromMap('n2', {
        'toUid': 'u1',
        'kind': 'post_removed',
        'title': 'Post removed',
        'body': 'An administrator removed your post.',
        'fromName': 'Principal',
        'createdAt': Timestamp.fromDate(sent),
        'readAt': Timestamp.fromDate(sent.add(const Duration(hours: 1))),
        'ref': {'type': 'public_post', 'id': 'p9'},
      });
      expect(n.isRead, isTrue);
      expect(n.ref, (type: 'public_post', id: 'p9'));
    });

    test('reads a sensitive direct message', () {
      final notice = Notice.fromMap('n5', {
        'toUid': 'u1',
        'kind': 'direct_message',
        'title': 'Fee information',
        'body': 'Private details',
        'fromName': 'Bursar',
        'sensitive': true,
        'createdAt': Timestamp.fromDate(sent),
        'readAt': null,
      });
      expect(notice.kindLabel, 'Message');
      expect(notice.sensitive, isTrue);
    });

    test('a notice not yet stamped by the server still shows', () {
      final n = Notice.fromMap('n3', {
        'toUid': 'u1',
        'kind': 'verification_result',
        'title': 'T',
        'body': 'B',
        'fromName': 'Bursar',
        'createdAt': null,
        'readAt': null,
      });
      expect(n.createdAt, isNotNull);
    });

    test('an unknown kind is still a notice; a malformed ref is ignored', () {
      final n = Notice.fromMap('n4', {
        'toUid': 'u1',
        'kind': 'something_new',
        'title': 'T',
        'body': 'B',
        'fromName': '',
        'createdAt': Timestamp.fromDate(sent),
        'ref': {'type': 1},
      });
      expect(n.kindLabel, 'Notice');
      expect(n.ref, isNull);
    });
  });

  test('every notice kind has a unique wire name and a label', () {
    final wires = {for (final k in NoticeKind.values) k.wire};
    expect(wires.length, NoticeKind.values.length);
    for (final k in NoticeKind.values) {
      expect(NoticeKind.labelFor(k.wire), k.label);
    }
  });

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
