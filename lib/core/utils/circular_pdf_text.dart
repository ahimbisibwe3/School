part of 'result_pdf.dart';

/// "1000000" as "1,000,000".
String _grouped(int amount) => amount.toString().replaceAllMapped(
  RegExp(r'\B(?=(\d{3})+(?!\d))'),
  (_) => ',',
);

/// "17:00" as "5:00 pm"; anything else as it was typed.
String _clock(String time) {
  final m = RegExp(r'^([0-2]\d):([0-5]\d)$').firstMatch(time);
  if (m == null) return time;
  final hour = int.parse(m[1]!);
  final h = hour % 12 == 0 ? 12 : hour % 12;
  return '$h:${m[2]} ${hour < 12 ? 'am' : 'pm'}';
}
