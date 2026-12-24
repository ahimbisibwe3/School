import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/utils/initials.dart';

part 'director_report_type.dart';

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

  /// What the report is called: what he typed, else the built-in label.
  String get typeLabel => typeName.isNotEmpty
      ? typeName
      : (DirectorReportType.known(type)?.label ?? type);

  factory DirectorReport.fromMap(String id, Map<String, dynamic> data) {
    final released = data['releasedAt'];
    return DirectorReport(
      id: id,
      type: data['type'] as String? ?? '',
      typeName: data['typeName'] as String? ?? '',
      period: data['period'] as String? ?? '',
      from: data['from'] as String?,
      to: data['to'] as String?,
      adjusted: [
        for (final a in data['adjusted'] as List? ?? const []) '$a',
      ],
      version: (data['version'] as num?)?.toInt() ?? 1,
      title: data['title'] as String? ?? '',
      note: data['note'] as String? ?? '',
      figures: Map<String, dynamic>.from(data['figures'] as Map? ?? const {}),
      releasedByName: data['releasedByName'] as String? ?? '',
      releasedByRole: data['releasedByRole'] as String? ?? '',
      releasedAt: released is Timestamp ? released.toDate() : null,
      preparedBy: ReportStamp.fromMap(data['preparedBy']),
      verifiedBy: ReportStamp.fromMap(data['verifiedBy']),
    );
  }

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
    final have = <String>{...released};
    final missing = <String>[];
    for (final form in _forms(partsPerYear)) {
      final parsed = <(int, int)>[];
      for (final p in have) {
        final m = form.pattern.firstMatch(p);
        if (m == null) continue;
        final part = int.parse(m.group(2)!);
        if (part >= 1 && part <= form.parts) {
          parsed.add((int.parse(m.group(1)!), part));
        }
      }
      parsed.sort((a, b) => a.$1 != b.$1 ? a.$1 - b.$1 : a.$2 - b.$2);
      if (parsed.length < 2) continue;
      var year = parsed.first.$1;
      var part = parsed.first.$2;
      final last = parsed.last;
      while (year < last.$1 || (year == last.$1 && part < last.$2)) {
        final label = form.label(year, part);
        if (!have.contains(label)) missing.add(label);
        part++;
        if (part > form.parts) {
          part = 1;
          year++;
        }
      }
    }
    return missing;
  }

  static List<({RegExp pattern, int parts, String Function(int, int) label})>
      _forms(int partsPerYear) => [
            (
              pattern: RegExp(r'^(\d{4})-S(\d)$'),
              parts: partsPerYear,
              label: (y, p) => '$y-S$p',
            ),
            (
              pattern: RegExp(r'^(\d{4})-Q(\d)$'),
              parts: 4,
              label: (y, p) => '$y-Q$p',
            ),
            (
              pattern: RegExp(r'^(\d{4})-(\d{2})$'),
              parts: 12,
              label: (y, p) => '$y-${p.toString().padLeft(2, '0')}',
            ),
          ];
}
