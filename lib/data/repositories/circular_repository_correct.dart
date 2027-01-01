part of 'circular_repository.dart';

extension CircularRepositoryCorrect on CircularRepository {
  /// Replaces what a student was given, logging [reason] and the old content.
  Future<void> correct(CircularIssue next, String reason) =>
      _correct(next, reason);

  /// What each student has brought, by payment number.
  Stream<Map<String, CircularReceipt>> watchReceipts(String semester) =>
      _watchReceipts(semester);

  /// Records what one student has brought. Only after publishing.
  Future<void> saveReceipt(CircularReceipt receipt) =>
      _saveReceiptGated(receipt);

  /// Reminders already sent for [semester], by payment number, oldest first.
  Stream<Map<String, List<CircularReminder>>> watchReminders(String semester) =>
      _watchReminders(semester);

  /// Sends reminders. Each is a record of that day and is never changed.
  Future<void> sendReminders(List<CircularReminder> reminders) =>
      _sendReminders(reminders);
}
