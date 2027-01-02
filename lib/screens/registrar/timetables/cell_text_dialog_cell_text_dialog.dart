part of 'cell_text_dialog.dart';

/// What the dialog returns.
typedef CellEdit = ({String text, String subjectId, int? start, int? end});

/// Edit one box. When the timetable has a program set, the subjects of that
/// program (narrowed by year and semester, if set) are offered to tap, so the
/// Registrar need not type them.
class CellTextDialog extends StatefulWidget {
  final String boxLabel;
  final String initialText;

  /// ProgramType name, or '' for all programs. 0 = all years / semesters.
  final String programType;
  final int year;
  final int semester;

  /// A time box of a class timetable: also asks when the row starts and ends.
  final bool isTimeBox;
  final String initialSubjectId;
  final int? initialStart;
  final int? initialEnd;

  const CellTextDialog({
    this.isTimeBox = false,
    this.initialSubjectId = '',
    this.initialStart,
    this.initialEnd,
    super.key,
    required this.boxLabel,
    required this.initialText,
    required this.programType,
    required this.year,
    required this.semester,
  });

  @override
  State<CellTextDialog> createState() => _CellTextDialogState();
}
