part of 'zoomable_timetable_grid.dart';

/// The grid's zoom level: pinch sets it, and the toolbar buttons step it.
class TimetableZoomController extends ValueNotifier<double> {
  static const double min = 0.5;
  static const double max = 2.5;
  static const double step = 0.25;

  TimetableZoomController() : super(1.0);

  void zoomIn() => value = (value + step).clamp(min, max);
  void zoomOut() => value = (value - step).clamp(min, max);
  void reset() => value = 1.0;

  /// "100%".
  String get label => '${(value * 100).round()}%';
}

/// [TimetableGrid] with pinch-to-zoom. Two fingers zoom; one finger scrolls.
class ZoomableTimetableGrid extends StatefulWidget {
  final Timetable timetable;
  final bool editable;
  final CellRange? selection;
  final void Function(int row, int col)? onCellTap;
  final void Function(int row, int col)? onCellDoubleTap;
  final void Function(int row)? onRowHeaderTap;
  final void Function(int col)? onColHeaderTap;
  final void Function(int row, Offset at)? onRowHeaderMenu;
  final void Function(int col, Offset at)? onColHeaderMenu;

  /// Share one to drive the zoom from buttons; otherwise pinch alone.
  final TimetableZoomController? controller;

  const ZoomableTimetableGrid({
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
    this.controller,
  });

  @override
  State<ZoomableTimetableGrid> createState() => _ZoomableTimetableGridState();
}
