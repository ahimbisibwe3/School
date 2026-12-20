// ignore_for_file: invalid_use_of_protected_member
part of 'staff_awaiting_screen.dart';

extension _StaffAwaitingScreenStateSay on _StaffAwaitingScreenState {
  void _say(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _check() async {
    setState(() => _busy = true);
    try {
      final done = await context.read<AuthProvider>().checkEmailVerified();
      _say(done
          ? 'Email confirmed. Waiting for approval.'
          : 'Your email is not confirmed yet. Open the link we sent you.');
    } on AppFailure catch (e) {
      _say(e.message);
    } catch (_) {
      _say('Could not check. Check your internet and try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _reapply() async {
    final application = context.read<AuthProvider>().application;
    if (application == null) return;
    final name = TextEditingController(text: application.name);
    final phone = TextEditingController(text: application.phone);
    final position = TextEditingController(text: application.position);
    final description = TextEditingController(text: application.description);
    final send = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Correct your application'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                  controller: name,
                  decoration: const InputDecoration(labelText: 'Full name')),
              TextField(
                  controller: phone,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(labelText: 'Phone')),
              TextField(
                  controller: position,
                  decoration: const InputDecoration(labelText: 'Position')),
              TextField(
                  controller: description,
                  decoration: const InputDecoration(
                      labelText: 'Qualifications and duties')),
            ],
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Apply again')),
        ],
      ),
    );
    final values = [name, phone, position, description]
        .map((c) => c.text.trim())
        .toList();
    for (final c in [name, phone, position, description]) {
      c.dispose();
    }
    if (send != true || !mounted) return;
    setState(() => _busy = true);
    try {
      await context.read<AuthProvider>().reapply(
            name: values[0],
            phone: values[1],
            position: values[2],
            description: values[3],
          );
      _say('Your application was sent again.');
    } on AppFailure catch (e) {
      _say(e.message);
    } catch (_) {
      _say('Could not send. Check your internet and try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }
}
