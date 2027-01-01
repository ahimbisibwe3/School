part of 'class_screen.dart';

extension _ClassScreenStateAddSubject on _ClassScreenState {
  Future<void> _addSubject(int year, int semester) async {
    final added = await showDialog<bool>(
      context: context,
      builder: (_) => AddSubjectDialog(
        repository: StructureRepository(),
        track: widget.group.programType,
        year: year,
        semester: semester,
      ),
    );
    if (added == true && mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Subject added.')));
    }
  }
}
