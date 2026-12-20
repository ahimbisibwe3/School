part of 'result_pdf.dart';

/// "1000000" as "1,000,000".
String _grouped(int amount) => amount.toString().replaceAllMapped(
  RegExp(r'\B(?=(\d{3})+(?!\d))'),
  (_) => ',',
);

/// Points a string takes at size 10: Helvetica digits are 5.56 wide, commas
/// and spaces 2.78, other characters about 5.5.
int _width(String value, int size) {
  var units = 0.0;
  for (final c in value.codeUnits) {
    units += c >= 48 && c <= 57
        ? 5.56
        : (c == 44 || c == 46 || c == 32 ? 2.78 : 5.5);
  }
  return (units * size / 10).ceil();
}

/// "2027-01-15" as "15 January 2027"; anything else as it was typed.
String _day(String iso) {
  final m = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(iso);
  if (m == null) return iso;
  final month = int.parse(m[2]!);
  if (month < 1 || month > 12) return iso;
  return '${int.parse(m[3]!)} ${_months[month - 1]} ${m[1]}';
}

/// "17:00" as "5:00 pm"; anything else as it was typed.
String _clock(String time) {
  final m = RegExp(r'^([0-2]\d):([0-5]\d)$').firstMatch(time);
  if (m == null) return time;
  final hour = int.parse(m[1]!);
  final h = hour % 12 == 0 ? 12 : hour % 12;
  return '$h:${m[2]} ${hour < 12 ? 'am' : 'pm'}';
}
