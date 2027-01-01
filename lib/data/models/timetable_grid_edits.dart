part of 'timetable.dart';

extension TimetableGridEdits on Timetable {
  Timetable withCell(int row, int col, TimetableCell cell) {
    final next = Map<String, TimetableCell>.from(cells);
    if (cell.isEmpty) {
      next.remove(Timetable.key(row, col));
    } else {
      next[Timetable.key(row, col)] = cell;
    }
    return copyWith(cells: next);
  }

  Timetable insertRow(int at) {
    if (rows >= Timetable.maxRows) return this;
    final next = <String, TimetableCell>{};
    cells.forEach((k, v) {
      final m = Timetable._keyPattern.firstMatch(k);
      if (m == null) return;
      final r = int.parse(m.group(1)!);
      final c = int.parse(m.group(2)!);
      next[Timetable.key(r >= at ? r + 1 : r, c)] = v;
    });
    return copyWith(rows: rows + 1, cells: next);
  }

  Timetable deleteRow(int at) {
    if (rows <= 1 || at < 0 || at >= rows) return this;
    final next = <String, TimetableCell>{};
    cells.forEach((k, v) {
      final m = Timetable._keyPattern.firstMatch(k);
      if (m == null) return;
      final r = int.parse(m.group(1)!);
      final c = int.parse(m.group(2)!);
      if (r == at) return;
      next[Timetable.key(r > at ? r - 1 : r, c)] = v;
    });
    return copyWith(rows: rows - 1, cells: next);
  }

  Timetable insertCol(int at) {
    if (cols >= Timetable.maxCols) return this;
    final next = <String, TimetableCell>{};
    cells.forEach((k, v) {
      final m = Timetable._keyPattern.firstMatch(k);
      if (m == null) return;
      final r = int.parse(m.group(1)!);
      final c = int.parse(m.group(2)!);
      next[Timetable.key(r, c >= at ? c + 1 : c)] = v;
    });
    final widths = List<int>.from(colWidths)..insert(at, Timetable.defaultColWidth);
    return copyWith(cols: cols + 1, cells: next, colWidths: widths);
  }

  Timetable deleteCol(int at) {
    if (cols <= 1 || at < 0 || at >= cols) return this;
    final next = <String, TimetableCell>{};
    cells.forEach((k, v) {
      final m = Timetable._keyPattern.firstMatch(k);
      if (m == null) return;
      final r = int.parse(m.group(1)!);
      final c = int.parse(m.group(2)!);
      if (c == at) return;
      next[Timetable.key(r, c > at ? c - 1 : c)] = v;
    });
    final widths = List<int>.from(colWidths)..removeAt(at);
    return copyWith(cols: cols - 1, cells: next, colWidths: widths);
  }

  Timetable withColWidth(int col, int width) {
    final widths = List<int>.from(colWidths);
    widths[col] = width.clamp(Timetable.minColWidth, Timetable.maxColWidth);
    return copyWith(colWidths: widths);
  }
}
