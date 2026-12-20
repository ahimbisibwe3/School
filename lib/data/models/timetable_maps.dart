part of 'timetable.dart';

extension TimetableMaps on Timetable {
  Map<String, dynamic> _cellsMap() =>
      {for (final e in cells.entries) e.key: e.value.toMap()};

  /// New-document fields; repository adds stamps.
  Map<String, dynamic> toCreateMap() => {
        'title': title,
        'type': type.value,
        'audience': audience.value,
        'status': status.name,
        'rows': rows,
        'cols': cols,
        'colWidths': colWidths,
        'cells': _cellsMap(),
        'footnotes': footnotes,
        if (subtitle.isNotEmpty) 'subtitle': subtitle,
        if (academicYear.isNotEmpty) 'academicYear': academicYear,
        if (programType.isNotEmpty) 'programType': programType,
        if (year > 0) 'year': year,
        if (semester > 0) 'semester': semester,
      };

  /// Update fields (not status); emptied optionals are deleted.
  Map<String, dynamic> toUpdateMap() => {
        'title': title,
        'type': type.value,
        'audience': audience.value,
        'rows': rows,
        'cols': cols,
        'colWidths': colWidths,
        'cells': _cellsMap(),
        'footnotes': footnotes,
        'subtitle':
            subtitle.isNotEmpty ? subtitle : FieldValue.delete(),
        'academicYear':
            academicYear.isNotEmpty ? academicYear : FieldValue.delete(),
        'programType':
            programType.isNotEmpty ? programType : FieldValue.delete(),
        'year': year > 0 ? year : FieldValue.delete(),
        'semester': semester > 0 ? semester : FieldValue.delete(),
      };
}
