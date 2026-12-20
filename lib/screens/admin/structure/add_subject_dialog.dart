import 'package:material_ui/material_ui.dart';
import '../../../core/constants/academic_structure.dart';
import '../../../core/errors/app_failure.dart';
import '../../../data/repositories/structure_repository.dart';
import '../../../widgets/forms/app_text_field.dart';

/// Adds a subject to a chosen class. Opened from the side drawer.
class AddSubjectDialog extends StatefulWidget {
  final StructureRepository repository;
  final ProgramType track;
  final int year;
  final int semester;

  const AddSubjectDialog({super.key, 
    required this.repository,
    required this.track,
    required this.year,
    required this.semester,
  });

  @override
  State<AddSubjectDialog> createState() => _AddSubjectDialogState();
}

class _AddSubjectDialogState extends State<AddSubjectDialog> {
  final _controller = TextEditingController();
  bool _submitting = false;
  AppFailure? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final name = _controller.text.trim();
    if (name.isEmpty) {
      setState(() => _error = const UnknownFailure('Enter a subject name.'));
      return;
    }
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      // createSubject validates year and semester.
      await widget.repository.createSubject(
        name: name,
        programType: widget.track,
        year: widget.year,
        semester: widget.semester,
      );
      if (mounted) Navigator.of(context).pop(true);
    } on AppFailure catch (e) {
      if (mounted) {
        setState(() {
          _error = e;
          _submitting = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = UnknownFailure(e.toString());
          _submitting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final label = kTrackDefinitions[widget.track]?.label ?? widget.track.name;
    return AlertDialog(
      title: const Text('Add a subject'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('$label · Year ${widget.year} · Semester ${widget.semester}'),
          const SizedBox(height: 12),
          AppTextField(
            controller: _controller,
            label: 'Subject Name',
            error: _error,
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: _submitting ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _submitting ? null : _submit,
          child: _submitting
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Text('Create'),
        ),
      ],
    );
  }
}
