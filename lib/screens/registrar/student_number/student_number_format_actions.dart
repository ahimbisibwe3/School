// ignore_for_file: invalid_use_of_protected_member, invalid_use_of_visible_for_testing_member

part of 'student_number_format_screen.dart';

extension _StudentNumberFormatActions on _StudentNumberFormatScreenState {
  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final formats = await _repository.load();
      if (!mounted) return;
      setState(() {
        _saved = formats;
        _fields.addAll([
          for (final f in formats.isEmpty ? [''] : formats)
            TextEditingController(text: f),
        ]);
        _loaded = true;
      });
    } on AppFailure catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  Future<bool> _confirm(String title, String message, String action) async {
    final answer = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(action),
          ),
        ],
      ),
    );
    return answer ?? false;
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final formats = _typed;
    if (formats.isEmpty) {
      setState(() => _error = const UnknownFailure('Enter a format.'));
      return;
    }
    await _run(() async {
      // Students whose numbers do not fit could no longer sign in.
      final students = await StudentRepository().watchAllStudents().first;
      final misfits = students
          .where((s) => StudentNumber.errorFor(s.studentNumber, formats) != null)
          .toList();
      if (!mounted) return;
      if (misfits.isNotEmpty &&
          !await _confirm(
            'Some students will not fit',
            '${misfits.length} admitted students, such as '
            '${misfits.first.studentNumber}, do not fit and cannot sign in. '
            'Cancel to add their format.',
            'Save anyway',
          )) {
        return;
      }
      await _repository.save(formats);
      _saved = formats;
      _note = 'Saved.';
    });
    if (mounted && _error == null && _note == 'Saved.') {
      Navigator.of(context).maybePop();
    }
  }

  Future<void> _delete() async {
    if (!await _confirm(
      'Delete the format?',
      'Any well-formed student number will then be accepted.',
      'Delete',
    )) {
      return;
    }
    await _run(() async {
      await _repository.delete();
      _saved = [];
      while (_fields.length > 1) {
        _fields.removeLast().dispose();
      }
      _fields.first.clear();
      _note = 'Format deleted.';
    });
  }
}
