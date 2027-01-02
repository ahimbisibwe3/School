part of 'cell_text_dialog.dart';

extension _CellTextDialogStateSubjectSection on _CellTextDialogState {
  Widget _subjectSection() {
    if (_program == null) {
      return const Padding(
        padding: EdgeInsets.only(top: 12),
        child: Text(
          'Set the program, year and semester under Timetable details to '
          'pick subjects here.',
          style: TextStyle(fontSize: 12),
        ),
      );
    }
    if (_loading) {
      return const Padding(
        padding: EdgeInsets.only(top: 16),
        child: Center(
          child: SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      );
    }
    if (_failed) {
      return const Padding(
        padding: EdgeInsets.only(top: 12),
        child: Text('Could not load subjects. You can still type.',
            style: TextStyle(fontSize: 12)),
      );
    }
    if (_subjects.isEmpty) {
      return Padding(
        padding: const EdgeInsets.only(top: 12),
        child: Text('No subjects are set up for $_scopeLabel yet.',
            style: const TextStyle(fontSize: 12)),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 14, bottom: 6),
          child: Text('Subjects: $_scopeLabel',
              style:
                  const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
        ),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final s in _subjects)
              ActionChip(
                label: Text(s.name),
                onPressed: () => _pick(s.name, subjectId: s.id),
              ),
          ],
        ),
      ],
    );
  }
}
