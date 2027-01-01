part of 'admission_letter_form.dart';

/// The fields of the admission letter the applicant is sent when admitted.
class AdmissionLetterControllers {
  final semester = TextEditingController();
  final className = TextEditingController();
  final startDate = TextEditingController();
  final subjects = TextEditingController();
  final requirements = TextEditingController();
  final schoolInfo = TextEditingController();

  void dispose() {
    semester.dispose();
    className.dispose();
    startDate.dispose();
    subjects.dispose();
    requirements.dispose();
    schoolInfo.dispose();
  }

  /// The letter as the Worker expects it, or what is missing.
  ({Map<String, dynamic>? offer, String? problem}) read() {
    final list = [
      for (final line in subjects.text.split('\n'))
        if (line.trim().isNotEmpty) line.trim(),
    ];
    final date = DateTime.tryParse(startDate.text.trim());
    if (semester.text.trim().isEmpty || className.text.trim().isEmpty) {
      return (offer: null, problem: 'Enter the semester and the class.');
    }
    if (date == null || startDate.text.trim().length != 10) {
      return (offer: null, problem: 'Choose the starting date.');
    }
    if (list.isEmpty) {
      return (offer: null, problem: 'List the subjects, one on each line.');
    }
    return (
      offer: {
        'semester': semester.text.trim(),
        'className': className.text.trim(),
        'startDate': startDate.text.trim(),
        'subjects': list,
        'requirements': requirements.text.trim(),
        'schoolInfo': schoolInfo.text.trim(),
      },
      problem: null,
    );
  }
}
