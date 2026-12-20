part of 'timetable.dart';

extension TimetableIsPublished on Timetable {
  bool get isPublished => status == TimetableStatus.published;

  Timetable copyWith({
    String? id,
    String? title,
    String? subtitle,
    String? academicYear,
    String? programType,
    int? year,
    int? semester,
    TimetableType? type,
    TimetableAudience? audience,
    TimetableStatus? status,
    int? rows,
    int? cols,
    List<int>? colWidths,
    Map<String, TimetableCell>? cells,
    List<String>? footnotes,
  }) {
    return Timetable(
      id: id ?? this.id,
      title: title ?? this.title,
      subtitle: subtitle ?? this.subtitle,
      academicYear: academicYear ?? this.academicYear,
      programType: programType ?? this.programType,
      year: year ?? this.year,
      semester: semester ?? this.semester,
      type: type ?? this.type,
      audience: audience ?? this.audience,
      status: status ?? this.status,
      rows: rows ?? this.rows,
      cols: cols ?? this.cols,
      colWidths: colWidths ?? this.colWidths,
      cells: cells ?? this.cells,
      footnotes: footnotes ?? this.footnotes,
      createdBy: createdBy,
      createdAt: createdAt,
      updatedAt: updatedAt,
      publishedAt: publishedAt,
    );
  }
}
