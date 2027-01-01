import 'package:cloud_firestore/cloud_firestore.dart';

part 'suspension_from_map.dart';

/// A student sent home. The student stays Active (so they stay on lists and
/// can still have marks published); this note carries the terms. The
/// Registrar sets it and ends it.
class Suspension {
  /// The offence, or why.
  final String reason;

  /// How many days the student stays at home.
  final int days;

  /// The return date, `yyyy-MM-dd`.
  final String returnDate;

  /// Who must come with the student, for example "Both parents".
  final String accompaniedBy;

  /// What to bring, typed freely for the offence.
  final String bring;
  final String byName;
  final DateTime? at;

  const Suspension({
    required this.reason,
    required this.days,
    required this.returnDate,
    required this.accompaniedBy,
    required this.bring,
    this.byName = '',
    this.at,
  });

  static const maxDays = 365;

  /// The date as `yyyy-MM-dd`.
  static String dateKey(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  /// [days] after [from], the day the student comes back.
  static DateTime returnOn(DateTime from, int days) =>
      DateTime(from.year, from.month, from.day).add(Duration(days: days));

  DateTime? get returnOnDate => DateTime.tryParse(returnDate);

  /// Still to be shown to the student: up to and including the return date.
  bool isCurrent(DateTime now) {
    final back = returnOnDate;
    if (back == null) return true;
    return !back.isBefore(DateTime(now.year, now.month, now.day));
  }

  /// The first problem with what the Registrar typed, or null.
  static String? check({
    required String reason,
    required int? days,
    required String returnDate,
    required String accompaniedBy,
    required String bring,
  }) {
    final r = reason.trim();
    if (r.length < 2 || r.length > 300) {
      return 'Give the reason, up to 300 letters.';
    }
    if (days == null || days < 1 || days > maxDays) {
      return 'Days at home must be from 1 to $maxDays.';
    }
    if (DateTime.tryParse(returnDate) == null || returnDate.length != 10) {
      return 'Pick the return date.';
    }
    final a = accompaniedBy.trim();
    if (a.length < 2 || a.length > 200) {
      return 'Say who must come with the student, up to 200 letters.';
    }
    final b = bring.trim();
    if (b.length < 2 || b.length > 500) {
      return 'Say what to bring, up to 500 letters.';
    }
    return null;
  }

  Map<String, Object?> toMap() => {
        'reason': reason.trim(),
        'days': days,
        'returnDate': returnDate,
        'accompaniedBy': accompaniedBy.trim(),
        'bring': bring.trim(),
        'at': FieldValue.serverTimestamp(),
      };

  static Suspension? fromMap(Object? raw) => _suspensionFromMap(raw);
}
