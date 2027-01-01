import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/utils/initials.dart';

part 'director_report_type.dart';
part 'director_report_type_label.dart';
part 'director_report_parts.dart';

/// One released report (`directorReports/{type}_{period}_v{version}`).
/// Released reports never change; a correction is the next version.
class DirectorReport {
  final String id;
  /// The id key of the type: one of [DirectorReportType] or one the
  /// Principal named himself; [typeName] is what he typed.
  final String type;
  final String typeName;
  final String period;

  /// The dates the report covers (`2026-07-06`), when he gave them.
  final String? from;
  final String? to;

  /// Lines he changed, added or removed from the counted figures, like
  /// `Enrolled students (edited)`. Empty when he released them as counted.
  final List<String> adjusted;
  final int version;
  final String title;
  final String note;
  final Map<String, dynamic> figures;
  final String releasedByName;
  final String releasedByRole;
  final DateTime? releasedAt;

  /// Who prepared it (typed stamp) and, for the Deputy's release the
  /// Principal approved, the Principal's verification mark. Reports released
  /// before these existed have neither.
  final ReportStamp? preparedBy;
  final ReportStamp? verifiedBy;

  const DirectorReport({
    required this.id,
    required this.type,
    this.typeName = '',
    required this.period,
    this.from,
    this.to,
    this.adjusted = const [],
    required this.version,
    required this.title,
    this.note = '',
    this.figures = const {},
    this.releasedByName = '',
    this.releasedByRole = '',
    this.releasedAt,
    this.preparedBy,
    this.verifiedBy,
  });

  /// The document id the rules require.
  static String idFor(String type, String period, int version) =>
      '${type}_${period}_v$version';

  factory DirectorReport.fromMap(String id, Map<String, dynamic> data) =>
      _reportFromMap(id, data);

  /// The newest version of each period, newest period first.
  static List<DirectorReport> latestPerPeriod(List<DirectorReport> all) {
    final best = <String, DirectorReport>{};
    for (final r in all) {
      final key = '${r.type}|${r.period}';
      final current = best[key];
      if (current == null || r.version > current.version) best[key] = r;
    }
    return best.values.toList()
      ..sort((a, b) => b.period.compareTo(a.period));
  }

  /// Periods between the first and last released one that have no release.
  /// A period is a year, then a part of the year, in one of three forms:
  /// `2026-S1` (semesters; [partsPerYear] says how many), `2026-Q1` (quarters)
  /// or `2026-07` (months). Each form is checked on its own, so a school that
  /// changes how it names periods is not told every period is missing. Any
  /// other wording is left out of the check.
  static List<String> missingPeriods(
    Iterable<String> released, {
    int partsPerYear = 2,
  }) {
    return _missingPeriods(released, partsPerYear);
  }
}
