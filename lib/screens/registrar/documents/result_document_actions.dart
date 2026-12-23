// ignore_for_file: invalid_use_of_protected_member, invalid_use_of_visible_for_testing_member

part of 'result_document_screen.dart';

extension _ResultDocumentActions on _ResultDocumentScreenState {
  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final template = await _templates.load();
      final existing = widget.existing;
      if (existing != null) {
        // A kept document is edited as it was saved.
        if (!mounted) return;
        _template = template;
        _document = ResultDocumentJson.fromJsonText(existing.content);
        setState(() => _version++);
        return;
      }
      final student = widget.student!;
      final school = await SchoolRepository().fetchBio();
      final coursework =
          await CourseworkRepository().forStudent(student.admissionNumber);
      final uhpab =
          (await UhpabRepository().watch(student.admissionNumber).first).units;
      // The history is extra: a transcript still prints without it.
      var history = <String>[];
      try {
        history = [
          for (final m in await StudentReentryRepository()
              .movementsOf(student.personKey))
            m.historyLine,
        ];
      } on AppFailure {
        // Leave it out.
      }
      if (!mounted) return;
      _history = history;
      _template = template;
      _school = school;
      _coursework = coursework;
      _uhpab = uhpab;
      setState(_fill);
    } catch (e) {
      if (!mounted) return;
      setState(
        () => _error = e is AppFailure
            ? e
            : const CourseworkFailure(
                'Could not load the results. Check your connection and try '
                'again.',
              ),
      );
    }
  }

  Future<bool> _confirmDiscard() async =>
      !_edited ||
      (await showDialog<bool>(
            context: context,
            builder: (context) => AlertDialog(
              title: const Text('Discard your edits?'),
              content: const Text(
                'Edits to this document are not kept. Save the PDF first if '
                'you need them.',
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: const Text('Cancel'),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(context, true),
                  child: const Text('Discard'),
                ),
              ],
            ),
          ) ??
          false);
}
