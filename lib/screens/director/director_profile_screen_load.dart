// ignore_for_file: invalid_use_of_protected_member
part of 'director_profile_screen.dart';

extension _DirectorProfileScreenStateLoad on _DirectorProfileScreenState {
  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final profile = await _school.fetchOwnProfile();
      _phone.text = profile.phone;
      _address.text = profile.address;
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
      await _staff.updateOwnName(_name.text);
      await _school.saveOwnProfile(DirectorProfile(
        phone: _phone.text,
        address: _address.text,
        photo: _photo,
        removePhoto: _removed,
      ));
      ProfileRepository.refresh();
      messenger.showSnackBar(const SnackBar(content: Text('Saved.')));
      if (mounted) Navigator.of(context).maybePop();
    } on AppFailure catch (e) {
      _error = e;
    }
    if (mounted) setState(() => _saving = false);
  }

  String? _limit(String? v, int max) =>
      (v ?? '').trim().length > max ? 'At most $max characters' : null;
}
