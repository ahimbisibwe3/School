part of 'coursework_screen.dart';

/// Enter, draft, publish and recall coursework.
class CourseworkScreen extends StatefulWidget {
  /// Opens straight on this course unit, without the class picker.
  final Subject? subject;

  /// With [subject], lists only this student.
  final String? admissionNumber;

  /// The set whose class was chosen; only that set (and retake students who
  /// attend with it) is listed. Null lists every set in the class.
  final num? setNumber;

  const CourseworkScreen({
    super.key,
    this.subject,
    this.admissionNumber,
    this.setNumber,
  });

  @override
  State<CourseworkScreen> createState() => _CourseworkScreenState();
}
