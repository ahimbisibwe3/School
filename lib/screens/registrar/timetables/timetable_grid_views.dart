part of 'timetable_grid.dart';

extension TimetableGridViews on TimetableGrid {
  Widget _box(int r, int c) {
    final cell = timetable.cell(r, c);
    final bgColor = cell.bg == null ? Colors.white : Color(cell.bg!);
    final fgColor = cell.fg != null
        ? Color(cell.fg!)
        : (ThemeData.estimateBrightnessForColor(bgColor) == Brightness.dark
            ? Colors.white
            : Colors.black87);
    final selected = selection?.contains(r, c) ?? false;

    final alignment = cell.align == 1
        ? Alignment.center
        : cell.align == 2
            ? Alignment.centerRight
            : Alignment.centerLeft;
    final textAlign = cell.align == 1
        ? TextAlign.center
        : cell.align == 2
            ? TextAlign.right
            : TextAlign.left;
    final fontSize =
        (cell.size == 0 ? 11.0 : (cell.size == 2 ? 17.0 : 13.5)) * scale;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onCellTap == null ? null : () => onCellTap!(r, c),
      onDoubleTap:
          onCellDoubleTap == null ? null : () => onCellDoubleTap!(r, c),
      child: Container(
        width: timetable.colWidths[c] * scale,
        constraints: BoxConstraints(minHeight: 44 * scale),
        padding:
            EdgeInsets.symmetric(horizontal: 6 * scale, vertical: 6 * scale),
        alignment: alignment,
        decoration: BoxDecoration(
          color: bgColor,
          border: Border.all(color: Colors.black26, width: 0.5),
        ),
        foregroundDecoration: selected
            ? BoxDecoration(
                color: AppColors.primary.withAlpha(35),
                border: Border.all(color: AppColors.primary, width: 2),
              )
            : null,
        child: Text(
          cell.text,
          textAlign: textAlign,
          style: TextStyle(
            color: fgColor,
            fontFamily: TimetableCell.fontFamilies[cell.font],
            fontSize: fontSize,
            fontWeight: cell.bold ? FontWeight.w700 : FontWeight.w400,
            fontStyle: cell.italic ? FontStyle.italic : FontStyle.normal,
          ),
        ),
      ),
    );
  }
}
