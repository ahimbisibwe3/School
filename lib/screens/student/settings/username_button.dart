import 'package:material_ui/material_ui.dart';
import '../../../widgets/common/app_icon.dart';

import '../../../data/services/student_account_api.dart';
import 'username_dialog.dart';

/// The Settings button for the username: "Set username" until one exists,
/// then "Edit username" with the current one filled in.
class UsernameButton extends StatefulWidget {
  const UsernameButton({super.key});

  @override
  State<UsernameButton> createState() => _UsernameButtonState();
}

class _UsernameButtonState extends State<UsernameButton> {
  String _current = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final api = StudentAccountApi();
    try {
      final details = await api.loginDetails();
      if (mounted) setState(() => _current = details.username);
    } catch (_) {
      // Keep the plain "Set username" label if the details cannot load.
    } finally {
      api.close();
    }
  }

  Future<void> _open() async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => UsernameDialog(initial: _current),
    );
    if (saved == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Your username was saved.')),
      );
      _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      icon: const AppIcon(AppIcons.businessman, size: 18),
      label: Text(_current.isEmpty ? 'Set username' : 'Edit username'),
      onPressed: _open,
    );
  }
}
