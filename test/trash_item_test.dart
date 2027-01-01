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
  group('TrashKind', () {
    test('wire names and collections match the rules', () {
      expect(TrashKind.disciplineReport.wire, 'discipline_report');
      expect(TrashKind.disciplineReport.collection, 'discipline_reports');
      expect(TrashKind.subject.collection, 'subjects');
      expect(TrashKind.tutorAssignment.collection, 'tutor_assignments');
      expect(TrashKind.timetable.collection, 'timetables');
    });

    test('students are never a kind', () {
      expect(TrashKind.parse('student'), isNull);
      expect(TrashKind.values.map((k) => k.collection), isNot(contains('students')));
    });
  });
  group('TrashItem', () {
    test('reads an item and its original id', () {
      final i = item();
      expect(i.kind, TrashKind.subject);
      expect(i.originalId, 's1');
      expect(i.snapshot['name'], 'Anatomy');
    });

    test('an unknown kind or a missing path is skipped', () {
      expect(TrashItem.fromMap('x', {'kind': 'student', 'originalPath': 'students/a'}), isNull);
      expect(TrashItem.fromMap('x', {'kind': 'subject'}), isNull);
    });

    test('is newest first', () {
      final older = item(id: 'a', at: DateTime(2026, 11, 1));
      final newer = item(id: 'b', at: DateTime(2026, 12, 1));
      expect(TrashItem.sorted([older, newer]).map((i) => i.id), ['b', 'a']);
    });

    test('search finds by name, type and date', () {
      final i = item(label: 'Anatomy 1', at: DateTime(2026, 12, 5));
      expect(i.matches(''), isTrue);
      expect(i.matches('anat'), isTrue);
      expect(i.matches('SUBJECT'), isTrue);
      expect(i.matches('2026-12'), isTrue);
      expect(i.matches('2026-11'), isFalse);
      expect(i.matches('physiology'), isFalse);
    });
  });
}
