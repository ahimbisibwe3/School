part of 'director_report.dart';

DirectorReport _reportFromMap(String id, Map<String, dynamic> data) {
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

List<String> _missingPeriods(Iterable<String> released, int partsPerYear) {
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

List<({RegExp pattern, int parts, String Function(int, int) label})>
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
