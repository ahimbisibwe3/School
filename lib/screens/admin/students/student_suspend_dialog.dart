import 'package:material_ui/material_ui.dart';

import '../../../data/models/student_record.dart';
import '../../../data/models/suspension.dart';

part 'student_suspend_dialog_days_changed.dart';

/// Asks the Registrar for the terms of a suspension. Null when cancelled.
Future<Suspension?> askSuspension(
  BuildContext context,
  StudentRecord student,
) =>
    showDialog<Suspension>(
      context: context,
      builder: (_) => _SuspendDialog(student: student),
    );

class _SuspendDialog extends StatefulWidget {
  final StudentRecord student;
  const _SuspendDialog({required this.student});

  @override
  State<_SuspendDialog> createState() => _SuspendDialogState();
}

class _SuspendDialogState extends State<_SuspendDialog> {
  final _reason = TextEditingController();
  final _days = TextEditingController();
  final _who = TextEditingController();
  final _bring = TextEditingController();
  DateTime? _returnDate;
  bool _datePicked = false;
  String? _error;

  @override
  void dispose() {
    _reason.dispose();
    _days.dispose();
    _who.dispose();
    _bring.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final date = _returnDate;
    return AlertDialog(
      title: const Text('Send home (suspend)'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${widget.student.name} stays on the class lists and sees these '
              'terms when they sign in.',
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _reason,
              maxLength: 300,
              decoration: const InputDecoration(labelText: 'Offence or reason'),
            ),
            TextField(
              controller: _days,
              keyboardType: TextInputType.number,
              onChanged: _daysChanged,
              decoration: const InputDecoration(labelText: 'Days at home'),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Text(
                    date == null
                        ? 'Return date: not set'
                        : 'Return date: ${Suspension.dateKey(date)}',
                  ),
                ),
                TextButton(onPressed: _pickDate, child: const Text('Change')),
              ],
            ),
            TextField(
              controller: _who,
              maxLength: 200,
              decoration: const InputDecoration(
                labelText: 'Who must come with the student',
                hintText: 'For example, both parents',
              ),
            ),
            TextField(
              controller: _bring,
              maxLength: 500,
              minLines: 2,
              maxLines: 4,
              decoration: const InputDecoration(labelText: 'What to bring'),
            ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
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
        FilledButton(onPressed: _save, child: const Text('Send home')),
      ],
    );
  }
}
