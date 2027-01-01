part of 'result_pdf.dart';

/// "15th January 2027" for "2027-01-15"; anything else as it was typed.
String _ordinalDay(String iso) {
  final m = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(iso);
  if (m == null) return iso;
  final month = int.parse(m[2]!);
  if (month < 1 || month > 12) return iso;
  final day = int.parse(m[3]!);
  return '$day${_ordinalSuffix(day)} ${_months[month - 1]} ${m[1]}';
}

String _ordinalSuffix(int day) {
  if (day % 100 >= 11 && day % 100 <= 13) return 'th';
  return switch (day % 10) { 1 => 'st', 2 => 'nd', 3 => 'rd', _ => 'th' };
}
