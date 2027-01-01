import 'dart:convert';
import 'dart:typed_data';
import 'package:intl/intl.dart';
import '../../data/models/student_fee.dart';
import '../constants/academic_structure.dart';
import 'money.dart';

part 'fee_export_fees_csv.dart';
part 'fee_export_clearance_pdf.dart';

String _programme(StudentFee fee) =>
    kTrackDefinitions[fee.programType]?.label ?? fee.programType.name;

/// Semesters up to [fee]'s still owing; a clearance slip needs none.
List<StudentFee> owingUpTo(StudentFee fee, List<StudentFee> records) => [
      for (final r in records)
        if (r.paymentNumber == fee.paymentNumber &&
            (r.year < fee.year ||
                (r.year == fee.year && r.semester <= fee.semester)) &&
            r.balance > 0)
          r,
    ];

/// Escapes a PDF string. Characters the font cannot show become "?".
String _pdfText(String value) => String.fromCharCodes([
      for (final c in value.runes)
        (c >= 32 && c < 127) || (c >= 160 && c <= 255) ? c : 63,
    ]).replaceAllMapped(RegExp(r'[\\()]'), (m) => '\\${m[0]}');
