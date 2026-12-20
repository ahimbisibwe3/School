import 'package:material_ui/material_ui.dart';
import '../../core/errors/app_failure.dart';
import '../../data/repositories/registration_repository.dart';

/// The Principal's and Deputy's switch for closing and reopening staff and
/// tutor self-registration.
class RegistrationSwitchTile extends StatefulWidget {
  const RegistrationSwitchTile({super.key});

  @override
  State<RegistrationSwitchTile> createState() => _RegistrationSwitchTileState();
}

class _RegistrationSwitchTileState extends State<RegistrationSwitchTile> {
  final _repository = RegistrationRepository();
  late final _stream = _repository.watchOpen();
  bool _busy = false;

  Future<void> _change(bool open) async {
    if (!open) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Close registration?'),
          content: const Text(
            'No new staff or tutor registrations until reopened. '
            'Waiting applications stay.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Close'),
            ),
          ],
        ),
      );
      if (ok != true || !mounted) return;
    }
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    try {
      await _repository.setOpen(open);
    } on AppFailure catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<bool>(
      stream: _stream,
      builder: (context, snapshot) {
        final open = snapshot.data ?? true;
        return SwitchListTile(
          secondary: Icon(open ? Icons.lock_open : Icons.lock),
          title: Text(open ? 'Registration is open' : 'Registration is closed'),
          subtitle: Text(
            open
                ? 'Staff and tutors can register themselves.'
                : 'Nobody can register until you reopen it.',
          ),
          value: open,
          onChanged: _busy || !snapshot.hasData ? null : _change,
        );
      },
    );
  }
}
