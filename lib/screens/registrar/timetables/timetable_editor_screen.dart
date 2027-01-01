import '../../../core/utils/staff_access.dart';
import 'package:material_ui/material_ui.dart';
import '../../../widgets/common/app_icon.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/models/timetable.dart';
import '../../../data/repositories/timetable_repository.dart';
import '../../../widgets/common/app_error_display.dart';
import '../../../widgets/common/app_loading_indicator.dart';
import 'cell_text_dialog.dart';
import 'timetable_grid.dart';
import 'zoomable_timetable_grid.dart';
import 'timetable_details_dialog.dart';

part 'editor_selection.dart';
part 'editor_cell_format.dart';
part 'editor_rows_cols.dart';
part 'editor_structure_bar.dart';
part 'editor_file_actions.dart';
part 'editor_keyboard.dart';
part 'editor_toolbar.dart';
part 'editor_history.dart';
part 'editor_file_actions_delete.dart';
part 'editor_structure_bar_footnote_panel.dart';
part 'editor_structure_bar_footnote_dialog.dart';
part 'timetable_editor_screen_range.dart';
part 'timetable_editor_screen_scaffold.dart';
part 'editor_rows_cols_more.dart';
part 'timetable_editor_screen_scaffold_more.dart';
part 'editor_cell_format_more.dart';

/// Registrar's grid editor (touch, mouse, keyboard; Ctrl+Z/Y/S).
class TimetableEditorScreen extends StatefulWidget {
  final String timetableId;

  const TimetableEditorScreen({super.key, required this.timetableId});

  @override
  State<TimetableEditorScreen> createState() => _TimetableEditorScreenState();
}

class _TimetableEditorScreenState extends State<TimetableEditorScreen> {
  static const int _undoLimit = 50;

  // A readable palette: neutrals, then brand and common highlight colours.
  static const List<int> _palette = [
    0xFFFFFFFF, 0xFFF2F2F2, 0xFFD9D9D9, 0xFF808080, 0xFF000000,
    0xFFFFF3CD, 0xFFFFE082, 0xFFFFCC80, 0xFFEF9A9A, 0xFFF8BBD0,
    0xFFE1BEE7, 0xFFC5CAE9, 0xFFBBDEFB, 0xFFB2EBF2, 0xFFC8E6C9,
    0xFFDCEDC8, 0xFF1F4E5F, 0xFF3A5F3A, 0xFFA67C2E, 0xFFB3261E,
  ];

  final _repository = TimetableRepository();
  final FocusNode _focus = FocusNode();
  final _zoom = TimetableZoomController();

  Timetable? _tt;
  AppFailure? _loadError;
  bool _dirty = false;
  bool _saving = false;
  bool _rangeMode = false;

  final List<Timetable> _undo = [];
  final List<Timetable> _redo = [];

  // Selection: anchor (where it started) and focus (the moving corner).
  int _anchorR = 0;
  int _anchorC = 0;
  int _focusR = 0;
  int _focusC = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _focus.dispose();
    _zoom.dispose();
    super.dispose();
  }

  // ---- change tracking ----------------------------------------------

  // ---- selection ----------------------------------------------------

  // ---- editing actions ---------------------------------------------

  // ---- details and footnotes ----------------------------------------

  // ---- save, publish, delete ----------------------------------------

  // ---- keyboard (desktop and web) ------------------------------------

  void _onCellDoubleTap(int r, int c) {
    setState(() {
      _anchorR = r;
      _focusR = r;
      _anchorC = c;
      _focusC = c;
    });
    _editText();
  }

  // ---- build ---------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    if (_loadError != null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Timetable')),
        body: AppErrorDisplay(failure: _loadError!, onRetry: _load),
      );
    }
    final tt = _tt;
    if (tt == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Timetable')),
        body: const AppLoadingIndicator(),
      );
    }

    final range = _range;
    final status = _rangeMode
        ? 'Tap the far corner of the range'
        : '${rangeLabel(range)}'
            '${range.isSingle ? '' : ' · ${range.rowCount} × ${range.colCount}'}';

    return PopScope(
      canPop: !_dirty,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmLeave();
      },
      child: Focus(
        focusNode: _focus,
        autofocus: true,
        onKeyEvent: _onKey,
        child: Scaffold(
          appBar: _editorAppBar(tt),
          body: _editorBody(tt, range, status),
        ),
      ),
    );
  }
}
