// ignore_for_file: invalid_use_of_protected_member

part of 'staff_register_screen.dart';

extension _StaffRegisterFormChildren on _StaffRegisterScreenState {
  List<Widget> _headerChildren() {
    return [
      Text(
        _isOther ? 'Register as staff' : 'Register as $_selected',
        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
      ),
      Align(
        alignment: Alignment.centerLeft,
        child: TextButton(
          onPressed:
              _submitting ? null : () => setState(() => _selected = null),
          child: const Text('Change position'),
        ),
      ),
      const SizedBox(height: 4),
    ];
  }

  List<Widget> _identityChildren(bool google, String googleEmail) {
    return [
      AppTextField(
        controller: _name,
        label: 'Full name',
        validator: _required,
      ),
      const SizedBox(height: 12),
      if (google)
        Text('Signed in with Google as $googleEmail.')
      else
        AppTextField(
          controller: _email,
          label: 'Email',
          keyboardType: TextInputType.emailAddress,
          validator: (v) => (v == null || !v.contains('@'))
              ? 'Enter a valid email'
              : null,
        ),
      const SizedBox(height: 12),
      AppTextField(
        controller: _phone,
        label: 'Phone',
        keyboardType: TextInputType.phone,
        validator: validatePhone,
      ),
    ];
  }

  List<Widget> _otherChildren() {
    return [
      if (_isOther) ...[
        const SizedBox(height: 12),
        AppTextField(
          controller: _title,
          label: 'Your job title',
          validator: (v) {
            if (_required(v) != null) return 'Required';
            if (StaffApplication.isSeniorTitle(v!)) {
              return 'The Principal adds that position';
            }
            return v.trim().length > 60 ? 'At most 60 characters' : null;
          },
        ),
        const SizedBox(height: 12),
        AppTextField(
          controller: _description,
          label: 'Short description of your duties',
          validator: (v) {
            if (_required(v, 5) != null) return 'Required';
            return v!.length > 500 ? 'At most 500 characters' : null;
          },
        ),
      ],
    ];
  }
}
