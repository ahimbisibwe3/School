part of 'result_pdf.dart';

/// Section 1. Blank dotted lines for a class circular; the student's own
/// details and balance when the circular is his.
void _circularStudent(
  _ResultLayout page,
  int number,
  String? name,
  String? code,
  CarriedBalance? balance, {
  List<(String, String)> bio = const [],
}) {
  _numbered(page, number, 'Student details');
  if (name == null) {
    _filledLine(page, "Student's Name:", null);
  } else if (bio.isEmpty) {
    _filledLine(page, "Student's Name:", name);
    if (code != null) _filledLine(page, 'Payment code:', code);
  } else {
    for (final (label, value) in bio) {
      _filledLine(page, '$label:', value);
    }
  }
  // No record at all leaves the line blank to be filled in by hand.
  final String? tuition = balance == null
      ? null
      : balance.tuitionClear
          ? '0'
          : _grouped(balance.tuitionBehind);
  _filledLine(
    page,
    'Balance from the Previous Semester: UGX',
    tuition,
  );
  if (balance != null && balance.requirementsBehind.isNotEmpty) {
    _para(
      page,
      [
        (
          'Requirements balance from the previous semester: '
              '${[
            for (final i in balance.requirementsBehind)
              '${i.name} x ${i.quantity}',
          ].join(', ')}.',
          false,
        ),
      ],
    );
  }
}
