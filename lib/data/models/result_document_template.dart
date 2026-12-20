part of 'result_document.dart';

/// Editable wording for result slips; [defaults] seeds it.
class DocumentTemplate {
  final Map<String, String> values;

  const DocumentTemplate(this.values);

  /// Field keys and what each is called, in the order shown.
  static const Map<String, String> labels = {
    'schoolName': 'School name',
    'motto': 'Motto',
    'address': 'Address',
    'contact': 'Telephone, email and website',
    'accreditation': 'Accreditation',
    'slipTitle': 'Result slip title',
    'transcriptTitle': 'Transcript title',
    'signatory1': 'First signature line',
    'signatory2': 'Second signature line',
    'footer': 'Note at the bottom',
  };

  /// The limit on each field. The rules check the same.
  static const int maxLength = 200;

  /// From www.configsch.ac.ug and the school badge.
  static const DocumentTemplate defaults = DocumentTemplate({
    'schoolName': 'configsch',
    // As on the school badge.
    'motto': 'We serve for better health',
    'address': 'configsch',
    'contact': 'www.configsch.ac.ug',
    // Filled from the school's verified codes, never typed.
    'accreditation': '',
    'slipTitle': 'Semester Result Slip',
    'transcriptTitle': 'Academic Transcript',
    'signatory1': 'Academic Registrar',
    'signatory2': 'Principal',
    'footer': 'Not valid without the signatures and the school stamp.',
  });

  /// Saved values over the defaults. A field saved as blank stays blank.
  factory DocumentTemplate.fromMap(Map<String, dynamic>? data) =>
      DocumentTemplate({
        for (final key in labels.keys)
          key: data?[key] is String
              ? data![key] as String
              : defaults.values[key]!,
      });

  String operator [](String key) => values[key] ?? '';
}

/// One course unit's line. Every cell is text, so that it can be corrected.
class ResultRow {
  String unit;
  String coursework;
  String uhpab;
  String grade;
  String points;

  ResultRow({
    this.unit = '',
    this.coursework = '',
    this.uhpab = '',
    this.grade = '',
    this.points = '',
  });
}

/// One semester's table.
class ResultSection {
  String heading;
  final List<ResultRow> rows;

  /// For example `GPA: 3.50`. Left out of the page when blank.
  String summary;

  ResultSection({required this.heading, required this.rows, this.summary = ''});
}

/// A `label: value` line about the student. Left out when the value is blank.
class ResultDetail {
  String label;
  String value;

  ResultDetail(this.label, this.value);
}
