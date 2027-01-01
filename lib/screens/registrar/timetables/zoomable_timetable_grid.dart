import 'package:material_ui/material_ui.dart';
import '../../../data/models/timetable.dart';
import 'timetable_grid.dart';

part 'zoomable_timetable_grid_parts.dart';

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
