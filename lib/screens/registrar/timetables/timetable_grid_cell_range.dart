part of 'timetable_grid.dart';

/// Inclusive selection, normalised top-left first.
class CellRange {
  final int r1;
  final int c1;
  final int r2;
  final int c2;

  const CellRange(this.r1, this.c1, this.r2, this.c2);

  factory CellRange.between(int ar, int ac, int fr, int fc) => CellRange(
        ar < fr ? ar : fr,
        ac < fc ? ac : fc,
        ar < fr ? fr : ar,
        ac < fc ? fc : ac,
      );

  bool contains(int r, int c) => r >= r1 && r <= r2 && c >= c1 && c <= c2;
  int get rowCount => r2 - r1 + 1;
  int get colCount => c2 - c1 + 1;
  bool get isSingle => r1 == r2 && c1 == c2;
}
