part of 'circular_reminder.dart';

extension CircularReminderIsEmpty on CircularReminder {
  /// Nothing is pending, so there is nothing to remind about.
  bool get isEmpty =>
      tuitionOwed <= 0 &&
      tuitionBehind <= 0 &&
      requirementsMissing.isEmpty &&
      requirementsBehind.isEmpty;

  /// Without the time sent and the stamp, which the repository adds.
  Map<String, dynamic> toMap() => {
        'semester': semester,
        'paymentNumber': paymentNumber,
        'seq': seq,
        'classKey': classKey,
        'tuitionOwed': tuitionOwed,
        'tuitionBehind': tuitionBehind,
        'requirementsMissing': [for (final i in requirementsMissing) i.toMap()],
        'requirementsBehind': [for (final i in requirementsBehind) i.toMap()],
        'note': note,
      };
}
