part of 'director_report.dart';

extension DirectorReportTypeLabel on DirectorReport {
  /// What the report is called: what he typed, else the built-in label.
  String get typeLabel => typeName.isNotEmpty
      ? typeName
      : (DirectorReportType.known(type)?.label ?? type);
}
