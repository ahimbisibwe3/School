import 'package:material_ui/material_ui.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/phone_number.dart';
import '../../../data/models/staff_position.dart';
import '../../../data/repositories/staff_repository.dart';
import '../../../widgets/common/app_error_display.dart';
import '../../../widgets/forms/app_text_field.dart';

part 'add_staff_dialog_submit.dart';

class AddStaffDialog extends StatefulWidget {
  final StaffRepository repository;

  const AddStaffDialog({super.key, required this.repository});

  @override
  State<AddStaffDialog> createState() => _AddStaffDialogState();
}

class _AddStaffDialogState extends State<AddStaffDialog> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();

  /// The Principal adds only these. Everyone else applies and is approved;
  /// the Directors appoint the Deputy.
  static const _options = [
    StaffPosition.registrar,
    StaffPosition.bursar,
  ];
  StaffPosition _selected = StaffPosition.registrar;
  bool _submitting = false;
  AppFailure? _error;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Add staff'),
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
              AppTextField(
                controller: _emailController,
                label: 'Email',
                keyboardType: TextInputType.emailAddress,
                validator: (v) => (v == null || !v.contains('@'))
                    ? 'Enter a valid email'
                    : null,
              ),
              const SizedBox(height: 12),
              AppTextField(
                controller: _phoneController,
                label: 'Phone',
                keyboardType: TextInputType.phone,
                validator: validatePhone,
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<StaffPosition>(
                initialValue: _selected,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Position'),
                items: [
                  for (final p in _options)
                    DropdownMenuItem<StaffPosition>(
                      value: p,
                      child: Text(p.title),
                    ),
                ],
                onChanged: _submitting
                    ? null
                    : (p) => setState(() => _selected = p!),
              ),
              const SizedBox(height: 8),
              const Text(
                'Other staff register themselves. Approve them under '
                'Applications.',
                style: TextStyle(fontSize: 12, color: AppColors.textMid),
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
