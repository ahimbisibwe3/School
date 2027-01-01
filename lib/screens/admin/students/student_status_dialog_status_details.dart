part of 'student_status_dialog.dart';

/// What the Registrar recorded for a status that needs it. A status that needs
/// nothing gets an empty one.
class StatusDetails {
  /// UHPAB letter that allows a transfer out.
  final String? transferLetter;

  /// Why a student is on leave, and for how many semesters.
  final String? leaveReason;
  final int? leaveSemesters;

  const StatusDetails({
    this.transferLetter,
    this.leaveReason,
    this.leaveSemesters,
  });

  /// Longest leave the rules accept.
  static const int maxLeaveSemesters = 8;

  /// Null when [value] is acceptable; otherwise what is wrong.
  static String? checkLetter(String value) {
    final v = value.trim();
    if (v.length < 2) return 'Enter the letter reference.';
    if (v.length > 100) return 'Keep it under 100 characters.';
    return null;
  }

  static String? checkReason(String value) {
    final v = value.trim();
    if (v.length < 2) return 'Enter the reason.';
    if (v.length > 300) return 'Keep it under 300 characters.';
    return null;
  }

  /// Null when [value] is a whole number from 1 to [maxLeaveSemesters].
  static String? checkSemesters(String value) {
    final n = int.tryParse(value.trim());
    if (n == null || n < 1 || n > maxLeaveSemesters) {
      return 'Enter 1 to $maxLeaveSemesters semesters.';
    }
    return null;
  }
}
