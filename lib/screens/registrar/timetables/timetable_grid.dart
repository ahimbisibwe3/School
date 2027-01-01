import 'package:material_ui/material_ui.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/models/timetable.dart';

part 'timetable_grid_views.dart';
part 'timetable_grid_cell_range.dart';
part 'timetable_grid_header_box.dart';

/// "A", "B", ... "T": spreadsheet-style column letter.
String columnLabel(int col) => String.fromCharCode(65 + col);

/// "A1" or "A1:C3".
String rangeLabel(CellRange range) {
  final first = '${columnLabel(range.c1)}${range.r1 + 1}';
  if (range.isSingle) return first;
  return '$first:${columnLabel(range.c2)}${range.r2 + 1}';
}

/// Scrollable grid; paper colours in both themes.
class TimetableGrid extends StatelessWidget {
  static const double rowHeaderWidth = 40;
  static const double colHeaderHeight = 28;

  final Timetable timetable;
  final bool editable;
  final CellRange? selection;
  final void Function(int row, int col)? onCellTap;
  final void Function(int row, int col)? onCellDoubleTap;
  final void Function(int row)? onRowHeaderTap;
  final void Function(int col)? onColHeaderTap;

  /// A second tap on a selected row (or column) number, or a long press on
  /// it, asks for its menu at the given screen position.
  final void Function(int row, Offset at)? onRowHeaderMenu;
  final void Function(int col, Offset at)? onColHeaderMenu;

  /// 1.0 is normal size; the whole grid (boxes, text, headers) is scaled.
  final double scale;

  /// Null scrolls normally; the zoom wrapper turns scrolling off while two
  /// fingers pinch.
  final ScrollPhysics? physics;

  const TimetableGrid({
    super.key,
    required this.timetable,
    this.editable = false,
    this.selection,
    this.onCellTap,
    this.onCellDoubleTap,
    this.onRowHeaderTap,
    this.onColHeaderTap,
    this.onRowHeaderMenu,
    this.onColHeaderMenu,
    this.scale = 1.0,
    this.physics,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: physics,
      child: SingleChildScrollView(
        physics: physics,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (editable) _columnHeaders(),
              for (var r = 0; r < timetable.rows; r++)
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (editable) _rowHeader(r),
                      for (var c = 0; c < timetable.cols; c++) _box(r, c),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _columnHeaders() {
    return Row(
      children: [
        SizedBox(
            width: rowHeaderWidth * scale, height: colHeaderHeight * scale),
        for (var c = 0; c < timetable.cols; c++)
          _headerBox(
            text: columnLabel(c),
            width: timetable.colWidths[c] * scale,
            height: colHeaderHeight * scale,
            highlighted:
                selection != null && c >= selection!.c1 && c <= selection!.c2,
            wholeSelected: selection != null &&
                selection!.c1 == c &&
                selection!.c2 == c &&
                selection!.r1 == 0 &&
                selection!.r2 == timetable.rows - 1,
            onTap: onColHeaderTap == null ? null : () => onColHeaderTap!(c),
            onMenu: onColHeaderMenu == null
                ? null
                : (at) => onColHeaderMenu!(c, at),
          ),
      ],
    );
  }

  Widget _rowHeader(int r) {
    return _headerBox(
      text: '${r + 1}',
      width: rowHeaderWidth * scale,
      height: 44 * scale,
      highlighted:
          selection != null && r >= selection!.r1 && r <= selection!.r2,
      wholeSelected: selection != null &&
          selection!.r1 == r &&
          selection!.r2 == r &&
          selection!.c1 == 0 &&
          selection!.c2 == timetable.cols - 1,
      onTap: onRowHeaderTap == null ? null : () => onRowHeaderTap!(r),
      onMenu:
          onRowHeaderMenu == null ? null : (at) => onRowHeaderMenu!(r, at),
    );
  }
}
