import 'package:material_ui/material_ui.dart';
import '../../../core/constants/staff_roles.dart';
import '../../../core/errors/app_failure.dart';
import '../../../data/models/staff_application.dart';
import '../../../data/repositories/staff_application_repository.dart';
import '../../../widgets/common/app_error_display.dart';
import '../../../widgets/forms/app_text_field.dart';

part 'application_dialogs_reject_application_dialog_state.dart';
part 'application_dialogs_approve.dart';

/// The roles a title can be given. Only an assistant or deputy to a defined
/// position (the Registrar or the Bursar) is offered a role; every other
/// title is approved with no roles and gets the notice screen.
Set<StaffRole> offeredRolesFor(String title) {
  final t = title.toLowerCase();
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

/// The offered role is ticked to start with; the approver may untick it.
Set<StaffRole> suggestedRolesFor(String title) => offeredRolesFor(title);

/// Confirm the title, choose roles, approve.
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
  late final Set<StaffRole> _roles =
      suggestedRolesFor(widget.application.position);
  bool _busy = false;
  AppFailure? _error;

  @override
  void initState() {
    super.initState();
    _title.addListener(_titleChanged);
  }

  /// Retyping the position changes which roles can be offered.
  void _titleChanged() {
    final offered = offeredRolesFor(_title.text);
    _roles
      ..removeWhere((r) => !offered.contains(r))
      ..addAll(offered.difference(_offeredBefore));
    _offeredBefore = offered;
    setState(() {});
  }

  late Set<StaffRole> _offeredBefore =
      offeredRolesFor(widget.application.position);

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
              const Text('Role (a title alone gives no access)',
                  style: TextStyle(fontWeight: FontWeight.w600)),
            for (final role in StaffRole.values)
              if (offered.contains(role))
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _roles.contains(role),
                  onChanged: _busy
                      ? null
                      : (v) => setState(
                          () => v! ? _roles.add(role) : _roles.remove(role)),
                  title: Text(role.label),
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

/// Reject with a reason the applicant can read.
class RejectApplicationDialog extends StatefulWidget {
  final StaffApplication application;
  final StaffApplicationRepository repository;

  const RejectApplicationDialog({
    super.key,
    required this.application,
    required this.repository,
  });

  @override
  State<RejectApplicationDialog> createState() =>
      _RejectApplicationDialogState();
}

