import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../providers/student_provider.dart';

/// Sets or changes the student's username: 4 to 20 letters, numbers or dots,
/// unique, and changeable once every 30 days.
class UsernameDialog extends StatefulWidget {
  final String initial;
  const UsernameDialog({super.key, this.initial = ''});

  @override
  State<UsernameDialog> createState() => _UsernameDialogState();
}

class _UsernameDialogState extends State<UsernameDialog> {
  late final _name = TextEditingController(text: widget.initial);
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final value = _name.text.trim().toLowerCase();
    if (!RegExp(r'^[a-z0-9.]{4,20}$').hasMatch(value)) {
      setState(() => _error = 'Use 4 to 20 letters, numbers or dots.');
      return;
    }
    final student = context.read<StudentProvider>();
    setState(() {
      _busy = true;
      _error = null;
    });
    final ok = await student.setUsername(value);
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop(true);
    } else {
      setState(() {
        _busy = false;
        _error = student.lastError?.message ?? 'Could not save. Try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.initial.isEmpty ? 'Set username' : 'Edit username'),
      content: TextField(
        controller: _name,
        autofocus: true,
        autocorrect: false,
        decoration: InputDecoration(
          labelText: 'Choose a username',
          errorText: _error,
        ),
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _busy ? null : _save,
          child: const Text('Save'),
        ),
      ],
    );
  }
}
