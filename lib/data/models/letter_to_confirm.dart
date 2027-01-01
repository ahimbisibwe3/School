import '../../core/constants/academic_structure.dart';
import 'class_setup.dart';

/// An admission letter waiting for the Bursar, with the class values it would
/// carry if confirmed now.
class LetterToConfirm {
  final String id;
  final String reference;
  final String fullName;
  final String intake;
  final String className;

  /// The program the letter is for (a new student's class is Year 1,
  /// Semester 1); null if the record names none this app knows.
  final ProgramType? track;
  final String semester;
  final String startDate;
  final List<String> subjects;
  final String schoolInfo;

  /// Null when the class has not been set up (the Bursar cannot confirm yet).
  final ClassSetup? setup;

  const LetterToConfirm({
    required this.id,
    required this.reference,
    required this.fullName,
    required this.intake,
    required this.className,
    this.track,
    required this.semester,
    required this.startDate,
    required this.subjects,
    required this.schoolInfo,
    required this.setup,
  });

  factory LetterToConfirm.fromJson(Map<String, dynamic> data) {
    final letter = Map<String, dynamic>.from(data['letter'] as Map? ?? const {});
    final setup = data['setup'];
    return LetterToConfirm(
      id: data['id'] as String? ?? '',
      reference: data['reference'] as String? ?? '',
      fullName: data['fullName'] as String? ?? '',
      intake: data['intake'] as String? ?? '',
      className: letter['className'] as String? ?? '',
      track: ProgramType.values.asNameMap()[letter['track']],
      semester: letter['semester'] as String? ?? '',
      startDate: letter['startDate'] as String? ?? '',
      subjects: ((letter['subjects'] as List?) ?? const []).cast<String>(),
      schoolInfo: letter['schoolInfo'] as String? ?? '',
      setup: setup is Map ? ClassSetup.fromMap(Map<String, dynamic>.from(setup)) : null,
    );
  }
}
