import 'package:material_ui/material_ui.dart';
import '../../../core/constants/staff_roles.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/models/staff_account.dart';
import '../../../data/repositories/staff_repository.dart';
import '../../../widgets/common/app_error_display.dart';

/// Assign catalogue roles.
class RolesDialog extends StatefulWidget {
  final StaffAccount staff;
  final StaffRepository repository;
  const RolesDialog({super.key, required this.staff, required this.repository});

  @override
  State<RolesDialog> createState() => _RolesDialogState();
}

class _RolesDialogState extends State<RolesDialog> {
  late final Set<StaffRole> _selected = {...widget.staff.roles};
  bool _busy = false;
  AppFailure? _error;

  Future<void> _save() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.repository.setRoles(
        staffId: widget.staff.id,
        roles: _selected.toList(),
      );
      if (mounted) Navigator.of(context).pop(true);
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
      title: Text('Roles for ${widget.staff.name}'),
      content: SizedBox(
        width: double.maxFinite,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                '${widget.staff.positionLabel}. With no roles the person '
                'sees only a welcome screen. Changes apply straight away.',
                style: const TextStyle(fontSize: 12, color: AppColors.textMid),
              ),
              const SizedBox(height: 8),
              for (final role in StaffRole.values)
                CheckboxListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  title: Text(role.label),
                  subtitle: Text(role.description),
                  value: _selected.contains(role),
                  onChanged: _busy
                      ? null
                      : (on) => setState(() {
                            if (on == true) {
                              _selected.add(role);
                            } else {
                              _selected.remove(role);
                            }
                          }),
                ),
              if (_error != null) ...[
                const SizedBox(height: 8),
                AppInlineError(failure: _error!),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: _busy ? null : _save,
          child: const Text('Save'),
        ),
      ],
    );
  }
}
