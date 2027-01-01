import 'package:cloud_firestore/cloud_firestore.dart';

/// A student's question about one file (`student_questions/{id}`).
class StudentQuestion {
  final String id;
  final String studentName;
  final String subjectId;
  final String topic;
  final String itemName;
  final String text;
  final DateTime createdAt;
  final bool removed;

  /// Null while the question is open.
  final String? answer;
  final String? tutorId;
  final String? tutorName;

  const StudentQuestion({
    required this.id,
    required this.studentName,
    required this.subjectId,
    required this.topic,
    required this.itemName,
    required this.text,
    required this.createdAt,
    this.removed = false,
    this.answer,
    this.tutorId,
    this.tutorName,
  });

  bool get isOpen => answer == null;

  factory StudentQuestion.fromMap(String id, Map<String, dynamic> data) =>
      StudentQuestion(
        id: id,
        studentName: data['studentName'] as String? ?? 'Student',
        subjectId: data['subjectId'] as String? ?? '',
        topic: data['topic'] as String? ?? '',
        itemName: data['itemName'] as String? ?? '',
        text: data['text'] as String? ?? '',
        createdAt:
            (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
        removed: data['removed'] == true,
        answer: data['answer'] as String?,
        tutorId: data['tutorId'] as String?,
        tutorName: data['tutorName'] as String?,
      );
}
