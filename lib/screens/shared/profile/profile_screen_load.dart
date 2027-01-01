// ignore_for_file: invalid_use_of_protected_member
part of 'profile_screen.dart';

extension _ProfileScreenStateLoad on _ProfileScreenState {
  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final tutorPhone = context.read<AuthProvider>().tutorAccount?.phone ?? '';
    try {
      final profile = await _repository.fetchOwn();
      _phone.text = profile.phone.isEmpty ? tutorPhone : profile.phone;
      _photo = profile.photo;
      _loaded = true;
    } on AppFailure catch (e) {
      _error = e;
    }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final messenger = ScaffoldMessenger.of(context);
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await _repository.saveOwn(
        UserProfile(
          phone: _phone.text,
          photo: _photo,
          removePhoto: _removed,
        ),
      );
      messenger.showSnackBar(const SnackBar(content: Text('Saved.')));
      if (mounted) Navigator.of(context).maybePop();
    } on AppFailure catch (e) {
      _error = e;
    }
    if (mounted) setState(() => _saving = false);
  }
}
