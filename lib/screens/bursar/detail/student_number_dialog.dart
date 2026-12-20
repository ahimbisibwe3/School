import 'package:material_ui/material_ui.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/utils/student_number.dart';
import '../../../data/repositories/fee_repository.dart';
import '../../../data/repositories/student_number_repository.dart';
import '../../../widgets/common/app_error_display.dart';
import '../../../widgets/forms/app_text_field.dart';

class StudentNumberDialog extends StatefulWidget {
  final FeeRepository repository;
  final String paymentNumber;
  const StudentNumberDialog({super.key, required this.repository, required this.paymentNumber});

  @override
  State<StudentNumberDialog> createState() => _StudentNumberDialogState();
}

class _StudentNumberDialogState extends State<StudentNumberDialog> {
  final _formKey = GlobalKey<FormState>();
  final _studentNumber = TextEditingController();
  AppFailure? _error;
  bool _busy = false;

  @override
  void dispose() {
    _studentNumber.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      final mismatch = await StudentNumberRepository().check(_studentNumber.text);
      if (mismatch != null) throw UnknownFailure(mismatch);
      await widget.repository.attachStudentNumber(widget.paymentNumber, _studentNumber.text);
      if (mounted) Navigator.of(context).pop();
    } on SentForApproval catch (e) {
      // Queued, not an error: close, so it cannot be sent twice.
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      Navigator.of(context).pop();
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    } on AppFailure catch (e) {
      if (mounted) {
        setState(() {
          _error = e;
          _busy = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Add student number'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Check it carefully. It cannot be changed afterwards.'),
            AppTextField(
              controller: _studentNumber,
              label: 'Student number',
              validator: (v) => StudentNumber.basicError(v ?? ''),
            ),
            if (_error != null) AppInlineError(failure: _error!),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _busy ? null : _save,
          child: const Text('Save'),
        ),
      ],
    );
  }
}
