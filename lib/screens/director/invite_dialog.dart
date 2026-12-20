import 'package:material_ui/material_ui.dart';

import '../../core/constants/user_role.dart';
import '../../core/errors/app_failure.dart';
import '../../core/utils/phone_number.dart';
import '../../data/repositories/staff_repository.dart';
import '../../widgets/common/app_error_display.dart';
import '../../widgets/forms/app_text_field.dart';

part 'invite_dialog_send.dart';

/// Invite a Director, the Principal or the Deputy by email. Pops with the
/// email when sent.
class InviteDialog extends StatefulWidget {
  final StaffRepository repository;
  final bool hasPrincipal;
  final bool hasDeputy;

  const InviteDialog({
    super.key,
    required this.repository,
    required this.hasPrincipal,
    required this.hasDeputy,
  });

  @override
  State<InviteDialog> createState() => _InviteDialogState();
}

class _InviteDialogState extends State<InviteDialog> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  late UserRole _role =
      widget.hasPrincipal ? UserRole.director : UserRole.principal;
  bool _sending = false;
  AppFailure? _error;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _phone.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Invite'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<UserRole>(
                initialValue: _role,
                decoration: const InputDecoration(labelText: 'Position'),
                items: [
                  if (!widget.hasPrincipal)
                    const DropdownMenuItem(
                      value: UserRole.principal,
                      child: Text('Principal'),
                    ),
                  if (!widget.hasDeputy)
                    const DropdownMenuItem(
                      value: UserRole.deputyPrincipal,
                      child: Text('Deputy Principal'),
                    ),
                  const DropdownMenuItem(
                    value: UserRole.director,
                    child: Text('Director'),
                  ),
                ],
                onChanged: (v) => _role = v ?? _role,
              ),
              const SizedBox(height: 12),
              AppTextField(
                controller: _name,
                label: 'Full name',
                validator: (v) {
                  final length = (v ?? '').trim().length;
                  return length < 2 || length > 100
                      ? 'Enter the full name'
                      : null;
                },
              ),
              const SizedBox(height: 12),
              AppTextField(
                controller: _email,
                label: 'Email',
                keyboardType: TextInputType.emailAddress,
                validator: (v) => (v == null || !v.contains('@'))
                    ? 'Enter a valid email'
                    : null,
              ),
              const SizedBox(height: 12),
              AppTextField(
                controller: _phone,
                label: 'Phone',
                keyboardType: TextInputType.phone,
                validator: validatePhone,
              ),
              if (_error != null) AppInlineError(failure: _error!),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _sending ? null : () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: _sending ? null : _send,
          child: Text(_sending ? 'Sending...' : 'Send invite'),
        ),
      ],
    );
  }
}
