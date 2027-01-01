import 'circular_plan.dart';

/// The Registrar's reporting date and time for one class.
class CircularDates {
  /// `YYYY-MM-DD`.
  final String reportingDate;

  /// `HH:mm`, for example "17:00" when reporting is before 5pm.
  final String reportingTime;
  final String note;

  /// The Registrar who set the dates, printed under the circular: name and
  /// position. Empty when not recorded; the PDF then says "Registrar" alone.
  final String signedName;
  final String signedPosition;

  const CircularDates({
    required this.reportingDate,
    required this.reportingTime,
    this.note = '',
    this.signedName = '',
    this.signedPosition = '',
  });

  factory CircularDates.fromMap(Map<String, dynamic> map) => CircularDates(
        reportingDate: map['reportingDate'] as String? ?? '',
        reportingTime: map['reportingTime'] as String? ?? '',
        note: map['note'] as String? ?? '',
        signedName: map['signedName'] as String? ?? '',
        signedPosition: map['signedPosition'] as String? ?? '',
      );

  /// Without the stamp. An empty note is left out.
  Map<String, dynamic> toMap() => {
        'reportingDate': reportingDate,
        'reportingTime': reportingTime,
        if (note.trim().isNotEmpty) 'note': note.trim(),
        if (signedName.trim().isNotEmpty) 'signedName': signedName.trim(),
        if (signedPosition.trim().isNotEmpty)
          'signedPosition': signedPosition.trim(),
      };

  /// The same dates signed by [name] in [position].
  CircularDates signedBy(String name, String position) => CircularDates(
        reportingDate: reportingDate,
        reportingTime: reportingTime,
        note: note,
        signedName: name,
        signedPosition: position,
      );

  List<String> get problems => [
        if (!isRealDay(reportingDate)) 'Choose a real reporting date.',
        if (!RegExp(r'^([01]\d|2[0-3]):[0-5]\d$').hasMatch(reportingTime))
          'Enter the time as 24-hour HH:mm, for example 17:00.',
        if (note.length > 300) 'The note is too long (300 letters at most).',
        if (signedName.length > 100 || signedPosition.length > 100)
          'The signer\u2019s name or position is too long.',
      ];
}
