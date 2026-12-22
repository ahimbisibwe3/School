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
  /// Periods look like `2026-S1`: a year, then a part of the year. A part
  /// is `S1`, `S2`, ... (semesters); [partsPerYear] says how many there are.
  static List<String> missingPeriods(
    Iterable<String> released, {
    int partsPerYear = 2,
  }) {
    final have = <String>{...released};
    final parsed = <(int, int)>[];
    for (final p in have) {
      final v = _parse(p);
      if (v != null && v.$2 >= 1 && v.$2 <= partsPerYear) parsed.add(v);
    }
    parsed.sort((a, b) => a.$1 != b.$1 ? a.$1 - b.$1 : a.$2 - b.$2);
    if (parsed.length < 2) return const [];
    final missing = <String>[];
    var year = parsed.first.$1;
    var part = parsed.first.$2;
    final last = parsed.last;
    while (year < last.$1 || (year == last.$1 && part < last.$2)) {
      final label = '$year-S$part';
      if (!have.contains(label)) missing.add(label);
      part++;
      if (part > partsPerYear) {
        part = 1;
        year++;
      }
    }
    return missing;
  }

  static (int, int)? _parse(String period) {
    final m = RegExp(r'^(\d{4})-S(\d)$').firstMatch(period);
    if (m == null) return null;
    return (int.parse(m.group(1)!), int.parse(m.group(2)!));
  }
}
