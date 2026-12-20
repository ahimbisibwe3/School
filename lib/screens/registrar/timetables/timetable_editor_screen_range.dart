part of 'timetable_editor_screen.dart';

extension _TimetableEditorScreenStateRange on _TimetableEditorScreenState {
  CellRange get _range =>
      CellRange.between(_anchorR, _anchorC, _focusR, _focusC);
}
