// ignore_for_file: invalid_use_of_protected_member
part of 'coursework_settings_screen.dart';

extension _CourseworkSettingsScreenStateSave on _CourseworkSettingsScreenState {
  Future<void> _save() async {
    final settings = _build();
    if (settings == null) return;
    final problem = settings.validate();
    if (problem != null) {
      setState(() => _error = problem);
      return;
    }
    if (!await _confirmChange()) return;
    if (!mounted) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    final messenger = ScaffoldMessenger.of(context);
    try {
      await _repo.save(settings);
      messenger.showSnackBar(const SnackBar(content: Text('Settings saved.')));
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) {
        setState(() => _error = 'Could not save. Only the Registrar can '
            'change these settings.');
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<bool> _confirmChange() async =>
      await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Save these changes?'),
          content: const Text('Marks not yet published follow the new '
              'settings. Published results keep the parts, pass mark and '
              'grade they were given.'),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Cancel')),
            TextButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Save')),
          ],
        ),
      ) ??
      false;
}
