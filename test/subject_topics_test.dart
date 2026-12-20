import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:configsch_mobile_app/core/constants/academic_structure.dart';
import 'package:configsch_mobile_app/data/models/content_item.dart';
import 'package:configsch_mobile_app/data/models/subject.dart';
import 'package:configsch_mobile_app/data/models/tutor_assignment.dart';

void main() {
  final now = DateTime(2026, 12, 1);

  TutorAssignment assignment(List<String> topics) => TutorAssignment(
        id: 't1_s1',
        tutorId: 't1',
        subjectId: 's1',
        assignedAt: now,
        topics: topics,
      );

  group('TutorAssignment topics', () {
    test('no topics means the whole subject, so any topic or none', () {
      final a = assignment(const []);
      expect(a.coversWholeSubject, isTrue);
      expect(a.covers(null), isTrue);
      expect(a.covers('Anatomy'), isTrue);
    });

    test('chosen topics cover only those, and a topic must be named', () {
      final a = assignment(const ['Anatomy', 'Physiology']);
      expect(a.coversWholeSubject, isFalse);
      expect(a.covers('Anatomy'), isTrue);
      expect(a.covers('Physiology'), isTrue);
      expect(a.covers('Biology'), isFalse);
      expect(a.covers(null), isFalse);
    });

    test('topics are written and read back', () {
      final map = assignment(const ['Anatomy']).toFirestore();
      expect(map['topics'], ['Anatomy']);
      expect(assignment(const []).toFirestore()['topics'], isEmpty);
    });
  });

  group('Subject topics', () {
    Subject subject(List<String> topics) => Subject(
          id: 's1',
          name: 'Anatomy and Physiology',
          programType: ProgramType.certificateNursing,
          year: 1,
          semester: 1,
          createdAt: now,
          topics: topics,
        );

    test('a subject without topics stores none', () {
      expect(subject(const []).toFirestore().containsKey('topics'), isFalse);
    });

    test('topics are stored when present', () {
      expect(subject(const ['Anatomy', 'Physiology']).toFirestore()['topics'],
          ['Anatomy', 'Physiology']);
    });
  });

  test('a content item keeps its topic when copied', () {
    final item = ContentItem(
      id: 'c1',
      subjectId: 's1',
      category: 'Notes',
      uploadedByTutorId: 't1',
      fileName: 'n.pdf',
      fileUrl: 'https://example.com/n.pdf',
      storagePath: 'subjects/s1/content/n.pdf',
      fileExtension: 'pdf',
      fileSizeBytes: 10,
      isArchived: false,
      uploadedAt: now,
      topic: 'Anatomy',
    );
    expect(item.copyWith(isArchived: true).topic, 'Anatomy');
    expect(item.toFirestore()['topic'], 'Anatomy');
    expect(
      ContentItem(
        id: 'c2',
        subjectId: 's1',
        category: 'Notes',
        uploadedByTutorId: 't1',
        fileName: 'n.pdf',
        fileUrl: 'u',
        storagePath: 'p',
        fileExtension: 'pdf',
        fileSizeBytes: 1,
        isArchived: false,
        uploadedAt: Timestamp.fromDate(now).toDate(),
      ).toFirestore().containsKey('topic'),
      isFalse,
    );
  });
}
