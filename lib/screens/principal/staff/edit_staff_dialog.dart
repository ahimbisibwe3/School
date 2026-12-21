import 'package:material_ui/material_ui.dart';
import '../../../core/errors/app_failure.dart';
import '../../../data/models/staff_account.dart';
import '../../../data/repositories/staff_repository.dart';
import '../../../widgets/common/app_error_display.dart';
import '../../../widgets/forms/app_text_field.dart';

part 'edit_staff_actions.dart';

/// Edit the name; email, position and role are fixed. The position is the
/// one the person chose when creating the account.
class EditStaffDialog extends StatefulWidget {
  final StaffRepository repository;
  final StaffAccount staff;

  const EditStaffDialog({super.key, 
    required this.repository,
    required this.staff,
  });

  @override
  State<EditStaffDialog> createState() => _EditStaffDialogState();
}

class _EditStaffDialogState extends State<EditStaffDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;

  bool _submitting = false;
  AppFailure? _error;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.staff.name);
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Edit details'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppTextField(
                controller: _nameController,
                label: 'Full name',
                validator: (v) => (v == null || v.trim().length < 2)
                    ? 'Enter the full name'
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                initialValue: widget.staff.email,
                enabled: false,
                decoration: const InputDecoration(
                  labelText: 'Email',
                  helperText: 'This is their login, so it cannot be changed '
                      'here.',
                  helperMaxLines: 2,
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                initialValue: widget.staff.positionLabel,
                enabled: false,
                decoration: const InputDecoration(labelText: 'Position'),
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                AppInlineError(failure: _error!),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _submitting ? null : () => Navigator.of(context).pop(false),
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
              : const Text('Save'),
        ),
      ],
    );
  }
}
