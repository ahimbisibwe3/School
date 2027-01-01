import 'package:cloud_firestore/cloud_firestore.dart';

/// Tutor-to-subject link, created by the Registrar only.
class TutorAssignment {
  final String id;
  final String tutorId;
  final String subjectId;
  final DateTime assignedAt;

  /// Topics covered; empty = whole subject.
  final List<String> topics;

  const TutorAssignment({
    required this.id,
    required this.tutorId,
    required this.subjectId,
    required this.assignedAt,
    this.topics = const [],
  });

  /// True when the tutor has the whole subject, not chosen topics.
  bool get coversWholeSubject => topics.isEmpty;

  /// Mirrors coversTopic() in rules.
  bool covers(String? topic) =>
      coversWholeSubject || (topic != null && topics.contains(topic));

  factory TutorAssignment.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data()!;
    return TutorAssignment(
      id: doc.id,
      tutorId: data['tutorId'] as String,
      subjectId: data['subjectId'] as String,
      assignedAt: (data['assignedAt'] as Timestamp).toDate(),
      topics: (data['topics'] as List?)?.whereType<String>().toList() ??
          const [],
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'tutorId': tutorId,
      'subjectId': subjectId,
      'assignedAt': Timestamp.fromDate(assignedAt),
      'topics': topics,
    };
  }
}
