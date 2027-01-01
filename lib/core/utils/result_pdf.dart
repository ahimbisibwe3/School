import 'dart:convert';
import 'dart:typed_data';
import '../../data/models/carried_balance.dart';
import '../../data/models/circular.dart';
import '../../data/models/circular_class.dart';
import '../../data/models/circular_dates.dart';
import '../../data/models/circular_plan.dart';
import '../../data/models/result_document.dart';
import '../../data/models/school_bio.dart';

part 'application_pdf.dart';
part 'circular_pdf.dart';
part 'circular_letter_text.dart';
part 'circular_pdf_end.dart';
part 'circular_pdf_parts.dart';
part 'circular_pdf_text.dart';
part 'circular_set_pdf.dart';
part 'result_pdf_assemble.dart';
part 'result_pdf_result_pdf.dart';
part 'result_pdf_layout.dart';
part 'result_pdf_heading.dart';
part 'result_pdf_body.dart';
part 'circular_letter_text_wrap_spans.dart';
part 'circular_letter_text_filled_line.dart';
part 'circular_pdf_parts_circular_heading.dart';
part 'circular_pdf_parts_circular_student.dart';
part 'circular_pdf_parts_circular_fees.dart';
part 'circular_pdf_parts_plan_sentence.dart';
part 'circular_pdf_end_circular_requirements.dart';
part 'circular_pdf_end_circular_reporting.dart';
part 'circular_letter_text_ordinal.dart';
part 'circular_pdf_signed_in_dates.dart';

const _left = 50;
const _bottom = 60;
const _top = 800;

/// The badge's side on the page, and where the text beside it starts.
const _logoSide = 80;
const _besideLogo = _left + _logoSide + 12;
const _photoSide = 80;

/// Table columns: where each starts and how many characters fit at size 10.
const _columns = [(50, 48), (330, 9), (400, 7), (455, 5), (500, 7)];
const _headings = ['Course unit', 'Course /40', 'UHPAB', 'Grade', 'Points'];

const _months = [
  'January', 'February', 'March', 'April', 'May', 'June', 'July',
  'August', 'September', 'October', 'November', 'December',
];

/// Wraps [value] to [width], at spaces if possible.
List<String> wrapText(String value, int width) {
  final lines = <String>[];
  var rest = value.trim();
  while (rest.length > width) {
    final space = rest.lastIndexOf(' ', width);
    final cut = space > 0 ? space : width;
    lines.add(rest.substring(0, cut).trimRight());
    rest = rest.substring(cut).trimLeft();
  }
  if (rest.isNotEmpty) lines.add(rest);
  return lines;
}

/// The width and height in pixels of a JPEG, or null if [bytes] is not one.
(int, int)? jpegSize(Uint8List bytes) {
  if (bytes.length < 4 || bytes[0] != 0xFF || bytes[1] != 0xD8) return null;
  var i = 2;
  // Segment: FF, kind, length. Frame header (C0-C2) holds size.
  while (i + 9 <= bytes.length && bytes[i] == 0xFF) {
    final kind = bytes[i + 1];
    if (kind >= 0xC0 && kind <= 0xC2) {
      return (
        bytes[i + 7] << 8 | bytes[i + 8],
        bytes[i + 5] << 8 | bytes[i + 6],
      );
    }
    i += 2 + (bytes[i + 2] << 8 | bytes[i + 3]);
  }
  return null;
}

/// One printed signature: who signed, in what position, and when.
typedef PrintedSignature = ({String name, String position, DateTime? date});

