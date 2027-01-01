// ignore_for_file: invalid_use_of_protected_member
part of 'departed_tutors_screen.dart';

extension _WorkPanelStateHandOver on _WorkPanelState {
  Future<void> _handOver(DepartedFile file) async {
    final done = await handOverHeldFile(
      context,
      widget.exits,
      fileId: file.id,
      subjectId: file.subjectId,
      topic: file.topic,
    );
    if (done && mounted) {
      setState(() {
        _work = widget.exits.loadDepartedWork(widget.tutor.id);
      });
    }
  }
}
