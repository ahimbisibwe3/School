import 'package:cloud_firestore/cloud_firestore.dart';
import '../../core/constants/academic_structure.dart';

/// A subject in one track, year and semester (those come from constants, not
/// Firestore).
class Subject {
  final String id;
  final String name;
  final ProgramType programType;
  final int year;
  final int semester;
  final DateTime createdAt;

  /// Topics for sharing among tutors; empty = undivided.
  final List<String> topics;

  const Subject({
    required this.id,
    required this.name,
    required this.programType,
    required this.year,
    required this.semester,
    required this.createdAt,
    this.topics = const [],
  });

  /// Valid year/semester for the track; check before creating.
  bool get hasValidYearSemester {
    final track = kTrackDefinitions[programType];
    if (track == null) return false;
    final maxSemester = track.semestersPerYear[year];
    if (maxSemester == null) return false; // year doesn't exist on this track
    return semester >= 1 && semester <= maxSemester;
  }

  /// This subject's track.
  TrackDefinition get track => kTrackDefinitions[programType]!;

  factory Subject.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data()!;
    return Subject(
      id: doc.id,
      name: data['name'] as String,
      programType: ProgramType.values.byName(data['programType'] as String),
      year: data['year'] as int,
      semester: data['semester'] as int,
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      topics: (data['topics'] as List?)?.whereType<String>().toList() ??
          const [],
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'name': name,
      'programType': programType.name,
      'year': year,
      'semester': semester,
      'createdAt': Timestamp.fromDate(createdAt),
      if (topics.isNotEmpty) 'topics': topics,
    };
  }
}
