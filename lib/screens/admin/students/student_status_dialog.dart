import 'package:material_ui/material_ui.dart';

import '../../../data/models/student_record.dart';
import '../../../data/models/student_status.dart';

part 'student_status_dialog_status_details.dart';
part 'student_status_dialog_transfer.dart';

/// Asks for what [status] needs recorded. Null when the Registrar cancels.
Future<StatusDetails?> askStatusDetails(
  BuildContext context,
  StudentRecord student,
  StudentStatus status,
) {
  if (!status.needsDetails) return Future.value(const StatusDetails());
  return showDialog<StatusDetails>(
    context: context,
    builder: (_) => _StatusDetailsDialog(student: student, status: status),
  );
}

class _StatusDetailsDialog extends StatefulWidget {
  final StudentRecord student;
  final StudentStatus status;

  const _StatusDetailsDialog({required this.student, required this.status});

  @override
  State<_StatusDetailsDialog> createState() => _StatusDetailsDialogState();
}

class _StatusDetailsDialogState extends State<_StatusDetailsDialog> {
  final _first = TextEditingController();
  final _second = TextEditingController();
  String? _firstError;
  String? _secondError;

  @override
  void dispose() {
    _first.dispose();
    _second.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(_transfer ? 'Transfer out' : 'Put on leave'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _transfer
                  ? '${widget.student.name} needs written UHPAB permission '
                      'to transfer out. Record the letter reference.'
                  : '${widget.student.name} stays at this semester until the '
                      'Registrar brings them back. Record why, and for how '
                      'many semesters.',
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _first,
              decoration: InputDecoration(
                labelText: _transfer ? 'UHPAB letter reference' : 'Reason',
                errorText: _firstError,
              ),
            ),
            if (!_transfer) ...[
              const SizedBox(height: 12),
              TextField(
                controller: _second,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: 'Number of semesters',
                  errorText: _secondError,
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _save,
          child: const Text('Save'),
        ),
      ],
    );
  }
}
