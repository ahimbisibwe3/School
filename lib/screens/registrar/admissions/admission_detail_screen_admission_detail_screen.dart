part of 'admission_detail_screen.dart';

/// Everything one applicant sent, with the photo and documents.
class AdmissionDetailScreen extends StatefulWidget {
  final AdmissionRecord record;

  /// Opened from the student's own screen: "Admitted as" is then plain text,
  /// so the two screens cannot be opened from each other without end.
  final bool openedFromStudent;

  const AdmissionDetailScreen({
    super.key,
    required this.record,
    this.openedFromStudent = false,
  });

  @override
  State<AdmissionDetailScreen> createState() => _AdmissionDetailScreenState();
}
