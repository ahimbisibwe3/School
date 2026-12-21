import 'package:material_ui/material_ui.dart';
import '../../../data/models/timetable.dart';
import 'timetable_grid.dart';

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

class _ZoomableTimetableGridState extends State<ZoomableTimetableGrid> {
  TimetableZoomController? _own;
  TimetableZoomController get _zoom =>
      widget.controller ?? (_own ??= TimetableZoomController());

  final Map<int, Offset> _pointers = {};
  double? _startDistance;
  double _startScale = 1;
  bool _pinching = false;

  @override
  void dispose() {
    _own?.dispose();
    super.dispose();
  }

  double _distance() {
    final points = _pointers.values.take(2).toList();
    return (points[0] - points[1]).distance;
  }

  void _down(PointerDownEvent e) {
    _pointers[e.pointer] = e.position;
    if (_pointers.length == 2) {
      _startDistance = _distance();
      _startScale = _zoom.value;
      setState(() => _pinching = true);
    }
  }

  void _move(PointerMoveEvent e) {
    if (!_pointers.containsKey(e.pointer)) return;
    _pointers[e.pointer] = e.position;
    final start = _startDistance;
    if (_pointers.length >= 2 && start != null && start > 0) {
      _zoom.value = (_startScale * _distance() / start)
          .clamp(TimetableZoomController.min, TimetableZoomController.max);
    }
  }

  void _up(PointerEvent e) {
    _pointers.remove(e.pointer);
    if (_pointers.length < 2) {
      _startDistance = null;
      if (_pinching) setState(() => _pinching = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: _down,
      onPointerMove: _move,
      onPointerUp: _up,
      onPointerCancel: _up,
      child: ValueListenableBuilder<double>(
        valueListenable: _zoom,
        builder: (context, scale, _) => TimetableGrid(
          timetable: widget.timetable,
          editable: widget.editable,
          selection: widget.selection,
          onCellTap: widget.onCellTap,
          onCellDoubleTap: widget.onCellDoubleTap,
          onRowHeaderTap: widget.onRowHeaderTap,
          onColHeaderTap: widget.onColHeaderTap,
          onRowHeaderMenu: widget.onRowHeaderMenu,
          onColHeaderMenu: widget.onColHeaderMenu,
          scale: scale,
          physics: _pinching ? const NeverScrollableScrollPhysics() : null,
        ),
      ),
    );
  }
}
