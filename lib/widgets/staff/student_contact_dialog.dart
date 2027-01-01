import 'package:material_ui/material_ui.dart';
import '../../core/errors/app_failure.dart';
import '../../data/models/office_alert.dart';
import '../../data/models/student_contact.dart';
import '../../data/repositories/student_contact_repository.dart';
import '../common/app_error_display.dart';
import '../forms/app_text_field.dart';

part 'student_contact_dialog_student_contact_dialog.dart';

part 'student_contact_dialog_edit_student_contact.dart';
part 'student_contact_dialog_phone_error.dart';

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
