import 'dart:io';
import 'dart:typed_data';
import 'package:configsch_mobile_app/core/utils/result_pdf.dart';
import 'package:configsch_mobile_app/data/models/result_document.dart';

Uint8List jpeg(int w, int h, int fill) => Uint8List.fromList([
  0xFF, 0xD8, 0xFF, 0xC0, 0x00, 0x11, 0x08, h >> 8, h & 255, w >> 8, w & 255, 0x03,
  for (var i = 0; i < 200; i++) (i * fill + 7) & 255,
]);

ResultDocument doc(int sections, int rows, String longText) => ResultDocument(
  wording: {
    'schoolName': 'CONFIGSCH School of Nursing and Midwifery',
    'motto': 'Care, Learn, Serve',
    'address': 'P.O. Box 12, Kampala',
    'accreditation': 'Accredited by UHPAB, code 123',
    'footer': 'Not valid without the school stamp. $longText',
    'signatureNote': 'Signed on behalf of the school',
  },
  title: 'Result slip',
  details: [
    ResultDetail('Name', 'Mary Namukasa $longText'),
    ResultDetail('Student number', 'CONFIGSCH/2026/001'),
    ResultDetail('Class', 'Year 2, Semester 1'),
  ],
  sections: [
    for (var s = 0; s < sections; s++)
      ResultSection(
        heading: 'Year ${s + 1}, Semester ${s % 2 + 1}',
        summary: s.isEven ? 'GPA 3.5' : '',
        rows: [
          for (var r = 0; r < rows; r++)
            ResultRow(
              unit: 'Course unit number ${r + 1} with a long name $longText',
              coursework: '${30 + r % 10}',
              uhpab: '${50 + r % 40}',
              grade: 'A',
              points: '4.0',
            ),
        ],
      ),
  ],
);

void main(List<String> args) {
  final out = Directory(args[0])..createSync(recursive: true);
  var n = 0;
  for (final sections in [0, 1, 3]) {
    for (final rows in [0, 5, 45]) {
      for (final lt in ['', 'lorem ipsum dolor sit amet consectetur adipiscing elit sed do eiusmod tempor incididunt ut labore']) {
        for (final logo in [null, jpeg(120, 100, 3)]) {
          for (final photo in [null, jpeg(90, 110, 5)]) {
            for (final sigs in [0, 2]) {
              final bytes = resultPdf(
                doc(sections, rows, lt),
                logo: logo,
                photo: photo,
                signatures: sigs == 0 ? null : [
                  for (var i = 0; i < sigs; i++)
                    (name: 'Signer $i', position: 'Principal', date: i == 0 ? DateTime(2026, 12, 1) : null),
                ],
                marks: sigs == 0 ? const [] : ['Prepared by: A', 'Verified by: B'],
              );
              File('${out.path}/case_${n++}.pdf').writeAsBytesSync(bytes);
            }
          }
        }
      }
    }
  }
  stdout.writeln('cases: $n');
}
