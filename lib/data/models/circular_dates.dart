import 'circular_plan.dart';

/// The Registrar's reporting date and time for one class.
class CircularDates {
  /// `YYYY-MM-DD`.
  final String reportingDate;

  /// `HH:mm`, for example "17:00" when reporting is before 5pm.
  final String reportingTime;
  final String note;

  const CircularDates({
    required this.reportingDate,
    required this.reportingTime,
    this.note = '',
  });

  factory CircularDates.fromMap(Map<String, dynamic> map) => CircularDates(
        reportingDate: map['reportingDate'] as String? ?? '',
        reportingTime: map['reportingTime'] as String? ?? '',
        note: map['note'] as String? ?? '',
      );

  /// Without the stamp. An empty note is left out.
  Map<String, dynamic> toMap() => {
        'reportingDate': reportingDate,
        'reportingTime': reportingTime,
        if (note.trim().isNotEmpty) 'note': note.trim(),
      };

  List<String> get problems => [
        if (!isRealDay(reportingDate)) 'Choose a real reporting date.',
        if (!RegExp(r'^([01]\d|2[0-3]):[0-5]\d$').hasMatch(reportingTime))
          'Enter the time as 24-hour HH:mm, for example 17:00.',
        if (note.length > 300) 'The note is too long (300 letters at most).',
      ];
}
