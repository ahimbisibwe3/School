import 'package:material_ui/material_ui.dart';

import '../../core/constants/user_role.dart';
import '../../core/errors/app_failure.dart';
import '../../core/utils/phone_number.dart';
import '../../data/repositories/staff_repository.dart';
import '../../widgets/common/app_error_display.dart';
import '../../widgets/forms/app_text_field.dart';

part 'invite_dialog_send.dart';

/// Invite by email to one of [roles]: the Directors page offers only
/// Director; the Principal page only the Principal and the Deputy still
/// missing. Pops with the email when sent.
class InviteDialog extends StatefulWidget {
  final StaffRepository repository;
  final List<UserRole> roles;

  const InviteDialog({
    super.key,
    required this.repository,
    required this.roles,
  });

  @override
  State<InviteDialog> createState() => _InviteDialogState();
}

class _InviteDialogState extends State<InviteDialog> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  late UserRole _role = widget.roles.first;

  static String _label(UserRole role) => switch (role) {
        UserRole.principal => 'Principal',
        UserRole.deputyPrincipal => 'Deputy Principal',
        _ => 'Director',
      };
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
      title: Text(
        widget.roles.length == 1 ? 'Invite a ${_label(_role)}' : 'Invite',
      ),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (widget.roles.length > 1) ...[
                DropdownButtonFormField<UserRole>(
                  initialValue: _role,
                  decoration: const InputDecoration(labelText: 'Position'),
                  items: [
                    for (final r in widget.roles)
                      DropdownMenuItem(value: r, child: Text(_label(r))),
                  ],
                  onChanged: (v) => _role = v ?? _role,
                ),
                const SizedBox(height: 12),
              ],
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
