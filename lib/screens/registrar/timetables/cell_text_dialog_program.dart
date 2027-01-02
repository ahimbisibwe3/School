// ignore_for_file: invalid_use_of_protected_member
part of 'cell_text_dialog.dart';

extension _CellTextDialogStateProgram on _CellTextDialogState {
  ProgramType? get _program {
    for (final p in ProgramType.values) {
      if (p.name == widget.programType) return p;
    }
    return null;
  }

  Future<void> _loadSubjects() async {
    final program = _program;
    if (program == null) return;
    setState(() => _loading = true);
    try {
      final list = await StructureRepository().subjectsFor(
        program,
        year: widget.year,
        semester: widget.semester,
      );
      if (mounted) setState(() => _subjects = list);
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _pick(String name, {String subjectId = ''}) {
    _subjectId = subjectId;
    _subjectName = name;
    _controller.text = name;
    _controller.selection = TextSelection.collapsed(offset: name.length);
  }

  String get _scopeLabel {
    final track = kTrackDefinitions[_program]?.label ?? '';
    final y = widget.year == 0 ? '' : ' · Year ${widget.year}';
    final s = widget.semester == 0 ? '' : ' · Semester ${widget.semester}';
    return '$track$y$s';
  }
}
