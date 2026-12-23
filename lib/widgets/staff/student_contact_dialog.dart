import 'package:material_ui/material_ui.dart';
import '../../core/errors/app_failure.dart';
import '../../data/models/office_alert.dart';
import '../../data/models/student_contact.dart';
import '../../data/repositories/student_contact_repository.dart';
import '../common/app_error_display.dart';
import '../forms/app_text_field.dart';

/// Loads what is on record for [sharedKey] (admission number key or payment
/// code), then opens the editor. Used by the Registrar and the Bursar, who
/// share these details; the other office is told about a change.
Future<void> editStudentContact(
  BuildContext context, {
  required String sharedKey,
  required String name,
  required Office office,
}) async {
  final repository = StudentContactRepository();
  final messenger = ScaffoldMessenger.of(context);
  StudentContact current;
  try {
    current = await repository.load(sharedKey);
  } on AppFailure catch (e) {
    messenger.showSnackBar(SnackBar(content: Text(e.message)));
    return;
  }
  if (!context.mounted) return;
  await showDialog<void>(
    context: context,
    builder: (_) => StudentContactDialog(
      repository: repository,
      sharedKey: sharedKey,
      name: name,
      office: office,
      initial: current,
    ),
  );
}

class StudentContactDialog extends StatefulWidget {
  final StudentContactRepository repository;
  final String sharedKey;
  final String name;
  final Office office;
  final StudentContact initial;

  const StudentContactDialog({
    super.key,
    required this.repository,
    required this.sharedKey,
    required this.name,
    required this.office,
    required this.initial,
  });

  @override
  State<StudentContactDialog> createState() => _StudentContactDialogState();
}

class _StudentContactDialogState extends State<StudentContactDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _phone = TextEditingController(text: widget.initial.phone);
  late final _email = TextEditingController(text: widget.initial.email);
  late final _parentPhone =
      TextEditingController(text: widget.initial.guardianPhone);
  late final _parentName =
      TextEditingController(text: widget.initial.guardianName);
  AppFailure? _error;
  bool _busy = false;

  @override
  void dispose() {
    _phone.dispose();
    _email.dispose();
    _parentPhone.dispose();
    _parentName.dispose();
    super.dispose();
  }

  String? _phoneError(String? v) =>
      (v ?? '').trim().length > 30 ? 'At most 30 characters' : null;

  String? _emailError(String? v) {
    final text = (v ?? '').trim();
    if (text.isEmpty) return null;
    if (text.length > 120) return 'At most 120 characters';
    return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(text)
        ? null
        : 'Enter a valid email address';
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      await widget.repository.save(
        widget.sharedKey,
        StudentContact(
          phone: _phone.text,
          email: _email.text,
          guardianPhone: _parentPhone.text,
          guardianName: _parentName.text,
        ),
        office: widget.office,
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
      title: const Text('Contact details'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(widget.name, style: Theme.of(context).textTheme.titleSmall),
              const SizedBox(height: 4),
              Text(
                'Shared with the ${widget.office.other.label}, who is told '
                'when you change them.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              AppTextField(
                controller: _phone,
                label: 'Student phone',
                keyboardType: TextInputType.phone,
                validator: _phoneError,
              ),
              AppTextField(
                controller: _email,
                label: 'Student email',
                keyboardType: TextInputType.emailAddress,
                validator: _emailError,
              ),
              AppTextField(
                controller: _parentName,
                label: 'Parent or guardian name',
                validator: (v) => (v ?? '').trim().length > 80
                    ? 'At most 80 characters'
                    : null,
              ),
              AppTextField(
                controller: _parentPhone,
                label: 'Parent or guardian phone',
                keyboardType: TextInputType.phone,
                validator: _phoneError,
              ),
              if (_error != null) AppInlineError(failure: _error!),
            ],
          ),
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
