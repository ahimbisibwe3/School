import 'package:material_ui/material_ui.dart';
import '../../../core/constants/academic_structure.dart';
import '../../../data/models/subject.dart';
import '../../../data/repositories/structure_repository.dart';

part 'cell_text_dialog_cell_text_dialog.dart';
part 'cell_text_dialog_program.dart';
part 'cell_text_dialog_subject_section.dart';
part 'cell_text_dialog_times.dart';

/// Common non-subject slots, offered whatever the timetable's program.
const List<String> kCommonSlots = ['Break', 'Lunch', 'Chapel', 'Free period'];

class _CellTextDialogState extends State<CellTextDialog> {
  late final TextEditingController _controller;
  List<Subject> _subjects = const [];
  bool _loading = false;
  bool _failed = false;

  // The subject picked, kept only while the box still shows its name.
  late String _subjectId = widget.initialSubjectId;
  late String _subjectName = widget.initialText;
  late int? _start = widget.initialStart;
  late int? _end = widget.initialEnd;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialText);
    _loadSubjects();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Box ${widget.boxLabel}'),
      content: SizedBox(
        width: 460,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: _controller,
                autofocus: true,
                minLines: 1,
                maxLines: 6,
                maxLength: 300,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  hintText: 'Type, or tap a subject below',
                  border: OutlineInputBorder(),
                ),
              ),
              if (!widget.isTimeBox) Padding(
                padding: const EdgeInsets.only(top: 14, bottom: 6),
                child: Text('Common slots',
                    style: const TextStyle(
                        fontSize: 12, fontWeight: FontWeight.w600)),
              ),
              if (!widget.isTimeBox) Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  for (final slot in kCommonSlots)
                    ActionChip(label: Text(slot), onPressed: () => _pick(slot)),
                ],
              ),
              if (widget.isTimeBox) _timesSection() else _subjectSection(),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: _done,
          child: const Text('Done'),
        ),
      ],
    );
  }
}
