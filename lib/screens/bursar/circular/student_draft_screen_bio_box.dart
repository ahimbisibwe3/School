part of 'student_draft_screen.dart';

/// The boxes of one detail row about the student.
class _BioBox {
  final label = TextEditingController();
  final value = TextEditingController();
  bool on;

  _BioBox(DraftBioRow row) : on = row.on {
    label.text = row.label;
    value.text = row.value;
  }

  void dispose() {
    label.dispose();
    value.dispose();
  }
}
