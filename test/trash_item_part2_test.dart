// ignore_for_file: unused_import
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:school_app/data/models/semester_end.dart';
import 'package:school_app/data/models/trash_item.dart';
import 'package:school_app/data/repositories/trash_repository.dart';

void main() {
  TrashItem item({
    String id = 't1',
    String kind = 'subject',
    String label = 'Anatomy',
    String path = 'subjects/s1',
    Map<String, dynamic> snapshot = const {'name': 'Anatomy'},
    DateTime? at,
  }) =>
      TrashItem.fromMap(id, {
        'kind': kind,
        'label': label,
        'originalPath': path,
        'snapshot': snapshot,
        'deletedBy': 'reg1',
        'deletedAt': Timestamp.fromDate(at ?? DateTime(2026, 12, 1)),
      })!;
  group('TrashRestore', () {
    const marker = 'SERVER_TIME';

    test('a report returns to the inbox undecided', () {
      final i = item(
        kind: 'discipline_report',
        path: 'discipline_reports/r1',
        snapshot: {
          'offence': 'Late',
          'state': 'ignored',
          'outcome': 'Noted',
          'decidedBy': 'reg1',
          'decidedAt': 'x',
        },
      );
      final data = TrashRestore.prepare(i, uid: 'reg1', serverTime: marker);
      expect(data['state'], 'pending');
      expect(data['outcome'], '');
      expect(data['decidedBy'], isNull);
      expect(data['decidedAt'], isNull);
      expect(data['offence'], 'Late');
    });

    test('a timetable is stamped as newly created', () {
      final i = item(
        kind: 'timetable',
        path: 'timetables/tt1',
        snapshot: {'title': 'Exams', 'createdBy': 'old', 'createdAt': 'old'},
      );
      final data = TrashRestore.prepare(i, uid: 'reg1', serverTime: marker);
      expect(data['createdBy'], 'reg1');
      expect(data['updatedBy'], 'reg1');
      expect(data['createdAt'], marker);
      expect(data['updatedAt'], marker);
      expect(data['title'], 'Exams');
    });

    test('other kinds come back exactly as they were', () {
      for (final k in ['subject', 'tutor_assignment']) {
        final i = item(kind: k, snapshot: {'name': 'N', 'extra': 1});
        expect(
          TrashRestore.prepare(i, uid: 'reg1', serverTime: marker),
          {'name': 'N', 'extra': 1},
        );
      }
    });

    test('the item keeps its own copy of the data', () {
      final i = item(snapshot: {'name': 'N'});
      TrashRestore.prepare(i, uid: 'reg1', serverTime: marker)['name'] = 'Changed';
      expect(i.snapshot['name'], 'N');
    });
  });
  test('a label falls back from name to title to the id', () {
    expect(TrashRepository.labelOf({'name': 'A'}, 'id'), 'A');
    expect(TrashRepository.labelOf({'title': 'T'}, 'id'), 'T');
    expect(TrashRepository.labelOf({'name': ' '}, 'id'), 'id');
    expect(TrashRepository.labelOf({}, 'id'), 'id');
  });
}
