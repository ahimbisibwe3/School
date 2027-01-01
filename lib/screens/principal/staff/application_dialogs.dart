import 'package:material_ui/material_ui.dart';
import '../../../core/constants/position_suggestions.dart';
import '../../../core/constants/staff_roles.dart';
import '../../../core/errors/app_failure.dart';
import '../../../data/models/staff_application.dart';
import '../../../data/repositories/staff_application_repository.dart';
import '../../../widgets/common/app_error_display.dart';
import '../../../widgets/forms/app_text_field.dart';

part 'application_dialogs_reject_application_dialog_state.dart';
part 'application_dialogs_approve.dart';
part 'application_reject_dialog.dart';

/// The roles a title can be given. A tutor gets the Tutor role, a nurse the
/// drug stock, and an assistant or deputy to the Registrar or the Bursar that
/// side's role; every other title is approved with no roles and gets the
/// notice screen.
Set<StaffRole> offeredRolesFor(String title) {
  final t = title.toLowerCase();
  // A tutor teaches: they are approved with the Tutor role.
  if (isTutorTitle(title)) return {StaffRole.tutor};
  // A nurse keeps the drug stock.
  if (RegExp(r'\bnurse\b').hasMatch(t) && !t.contains('assistant')) {
    return {StaffRole.nurse};
  }
  if (!t.contains('assistant') && !t.contains('deputy')) return {};
  if (t.contains('registrar')) return {StaffRole.registrarAssistant};
  if (t.contains('bursar') || t.contains('accountant')) {
    return {StaffRole.bursarAssistant};
  }
  return {};
}

/// Given automatically on approval.
Set<StaffRole> suggestedRolesFor(String title) => offeredRolesFor(title);

/// Confirm the title and approve; the title decides the role.
class ApproveApplicationDialog extends StatefulWidget {
  final StaffApplication application;
  final StaffApplicationRepository repository;

  const ApproveApplicationDialog({
    super.key,
    required this.application,
    required this.repository,
  });

  @override
  State<ApproveApplicationDialog> createState() =>
      _ApproveApplicationDialogState();
}

class _ApproveApplicationDialogState extends State<ApproveApplicationDialog> {
  late final TextEditingController _title =
      TextEditingController(text: widget.application.position);
  bool _busy = false;
  AppFailure? _error;

  @override
  void initState() {
    super.initState();
    _title.addListener(_titleChanged);
  }

  /// Retyping the position changes the role shown.
  void _titleChanged() => setState(() {});

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final a = widget.application;
    final offered = offeredRolesFor(_title.text);
    return AlertDialog(
      title: Text('Approve ${a.name}'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppTextField(controller: _title, label: 'Position'),
            const SizedBox(height: 8),
            if (offered.isEmpty)
              const Text(
                'This position needs no role. They can send notices to '
                'students and post to the Public Space.',
              )
            else
              for (final role in offered)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text('Role: ${role.label} (automatic)'),
                  subtitle: Text(role.description),
                ),
            if (_error != null) AppInlineError(failure: _error!),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _busy ? null : _approve,
          child: const Text('Approve'),
        ),
      ],
    );
  }
}


