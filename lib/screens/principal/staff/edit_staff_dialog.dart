import 'package:material_ui/material_ui.dart';
import '../../../core/constants/user_role.dart';
import '../../../core/errors/app_failure.dart';
import '../../../data/models/staff_account.dart';
import '../../../data/models/staff_position.dart';
import '../../../data/repositories/staff_position_repository.dart';
import '../../../data/repositories/staff_repository.dart';
import '../../../widgets/common/app_error_display.dart';
import '../../../widgets/forms/app_text_field.dart';

part 'edit_staff_actions.dart';
part 'edit_staff_dialog_has_editable_position.dart';
part 'edit_staff_position_field.dart';

/// Edit name and custom title; email and role are fixed.
class EditStaffDialog extends StatefulWidget {
  final StaffRepository repository;
  final StaffPositionRepository positionRepository;
  final StaffAccount staff;

  const EditStaffDialog({super.key, 
    required this.repository,
    required this.positionRepository,
    required this.staff,
  });

  @override
  State<EditStaffDialog> createState() => _EditStaffDialogState();
}

class _EditStaffDialogState extends State<EditStaffDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;

  List<String> _titles = const [];
  String? _selectedTitle;
  bool _loadingPositions = false;
  bool _submitting = false;
  AppFailure? _error;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.staff.name);
    if (_hasEditablePosition) {
      _selectedTitle = widget.staff.position?.trim();
      _loadingPositions = true;
      _loadPositions();
    }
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
              _positionField(),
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
          onPressed: (_submitting || _loadingPositions) ? null : _submit,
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
