part of 'school_bio.dart';

/// The largest photo or logo kept in a record; mirrors the rules.
const maxImageBytes = 200 * 1024;

class SchoolCode {
  final String value;

  /// Set by the Leading Director once checked.
  final bool verified;

  const SchoolCode({this.value = '', this.verified = false});
}

/// The three accreditation codes, in display order.
const schoolCodeLabels = {
  'moes': 'MoES registration',
  'unmc': 'UNMC accreditation',
  'uhpab': 'UHPAB centre number',
};
