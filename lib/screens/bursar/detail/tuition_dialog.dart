import 'package:material_ui/material_ui.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/utils/money.dart';
import '../../../data/models/student_fee.dart';
import '../../../data/repositories/fee_repository.dart';
import '../../../widgets/common/app_error_display.dart';
import '../../../widgets/forms/app_text_field.dart';

class TuitionDialog extends StatefulWidget {
  final FeeRepository repository;
  final StudentFee fee;
  const TuitionDialog({super.key, required this.repository, required this.fee});

  @override
  State<TuitionDialog> createState() => _TuitionDialogState();
}

class _TuitionDialogState extends State<TuitionDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _tuition = TextEditingController(text: '${widget.fee.tuition}');
  final _reason = TextEditingController();
  AppFailure? _error;
  bool _busy = false;

  @override
  void dispose() {
    _tuition.dispose();
    _reason.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      await widget.repository
          .setTuition(
        widget.fee.id,
        parseUgx(_tuition.text)!,
        reason: _reason.text,
      );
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
      title: const Text('Change tuition'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppTextField(
              controller: _tuition,
              label: 'Semester tuition (UGX)',
              keyboardType: TextInputType.number,
              validator: (v) => (parseUgx(v ?? '') ?? 0) > 0
                  ? null
                  : 'Enter the tuition in shillings',
            ),
            AppTextField(
              controller: _reason,
              label: 'Reason (kept in the tuition history)',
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
