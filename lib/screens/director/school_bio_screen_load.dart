// ignore_for_file: invalid_use_of_protected_member
part of 'school_bio_screen.dart';

extension _SchoolBioScreenStateLoad on _SchoolBioScreenState {
  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final bio = await _repository.fetchBio();
      _name.text = bio.name;
      _motto.text = bio.motto;
      _address.text = bio.address;
      _phone.text = bio.phone;
      _email.text = bio.email;
      _year.text = bio.yearFounded?.toString() ?? '';
      for (final key in schoolCodeLabels.keys) {
        _codes[key]!.text = bio.code(key).value;
        _verified[key] = bio.code(key).verified;
      }
      _logo = bio.logo;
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
      await _repository.saveBio(SchoolBio(
        name: _name.text,
        motto: _motto.text,
        address: _address.text,
        phone: _phone.text,
        email: _email.text,
        yearFounded: int.parse(_year.text.trim()),
        codes: {
          for (final key in schoolCodeLabels.keys)
            key: SchoolCode(
              value: _codes[key]!.text,
              verified: _verified[key] ?? false,
            ),
        },
        logo: _logo,
      ), removeLogo: _removed);
      messenger.showSnackBar(const SnackBar(content: Text('Saved.')));
      if (mounted) Navigator.of(context).maybePop();
    } on AppFailure catch (e) {
      _error = e;
    }
    if (mounted) setState(() => _saving = false);
  }

  Widget _field(
    TextEditingController controller,
    String label,
    int max, {
    TextInputType keyboardType = TextInputType.text,
  }) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: AppTextField(
          controller: controller,
          label: label,
          keyboardType: keyboardType,
          validator: (v) => (v ?? '').trim().length > max
              ? 'At most $max characters'
              : null,
        ),
      );
}
