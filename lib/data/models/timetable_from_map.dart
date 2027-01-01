part of 'timetable.dart';

Timetable _timetableFromMap(String id, Map<String, dynamic> data) {
    final rows = ((data['rows'] as num?)?.toInt() ?? 1).clamp(1, Timetable.maxRows);
    final cols = ((data['cols'] as num?)?.toInt() ?? 1).clamp(1, Timetable.maxCols);

    // Column widths: pad or trim so the list always matches `cols`.
    final rawWidths = (data['colWidths'] as List?)
            ?.map((e) => (e as num).toInt())
            .toList() ??
        <int>[];
    final widths = List<int>.generate(
      cols,
      (i) => (i < rawWidths.length ? rawWidths[i] : Timetable.defaultColWidth)
          .clamp(Timetable.minColWidth, Timetable.maxColWidth),
    );

    final cells = <String, TimetableCell>{};
    final rawCells = data['cells'] as Map<String, dynamic>? ?? {};
    rawCells.forEach((k, v) {
      final m = Timetable._keyPattern.firstMatch(k);
      if (m == null || v is! Map<String, dynamic>) return;
      final r = int.parse(m.group(1)!);
      final c = int.parse(m.group(2)!);
      if (r < rows && c < cols) cells[k] = TimetableCell.fromMap(v);
    });

    return Timetable(
      id: id,
      title: (data['title'] as String?) ?? '',
      subtitle: (data['subtitle'] as String?) ?? '',
      academicYear: (data['academicYear'] as String?) ?? '',
      programType: (data['programType'] as String?) ?? '',
      year: (data['year'] as num?)?.toInt() ?? 0,
      semester: (data['semester'] as num?)?.toInt() ?? 0,
      type: TimetableType.fromValue(data['type'] as String?),
      audience: TimetableAudience.fromValue(data['audience'] as String?),
      status: data['status'] == 'published'
          ? TimetableStatus.published
          : TimetableStatus.draft,
      rows: rows,
      cols: cols,
      colWidths: widths,
      cells: cells,
      footnotes:
          (data['footnotes'] as List?)?.map((e) => e.toString()).toList() ??
              const [],
      createdBy: (data['createdBy'] as String?) ?? '',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
      publishedAt: (data['publishedAt'] as Timestamp?)?.toDate(),
    );
}
