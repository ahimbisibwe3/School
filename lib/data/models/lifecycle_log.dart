/// What an automatic change did.
enum LogKind {
  missed('Paper missed'),
  pushback('Pushed back'),
  termination('Course terminated'),
  completed('Completed course'),
  retake('Retake');

  final String label;
  const LogKind(this.label);

  static LogKind? parse(Object? wire) {
    for (final k in values) {
      if (k.name == wire) return k;
    }
    return null;
  }
}

/// One automatic change made when results were published, with its reason.
/// Written once and never edited.
class LifecycleLogEntry {
  final LogKind kind;
  final String personId;
  final String admissionNumber;
  final String studentName;

  /// The semester whose results were published (the calendar's start date).
  final String semesterKey;
  final String reason;

  const LifecycleLogEntry({
    required this.kind,
    required this.personId,
    required this.admissionNumber,
    required this.studentName,
    required this.semesterKey,
    required this.reason,
  });

  /// What is stored, without the stamps.
  Map<String, Object> toMap() => {
        'kind': kind.name,
        'personId': personId,
        'admissionNumber': admissionNumber,
        'studentName': studentName,
        'semesterKey': semesterKey,
        'reason': reason,
      };
}

/// What a report needs from a logged change.
typedef LoggedChange = ({LogKind kind, String personId, DateTime at});
