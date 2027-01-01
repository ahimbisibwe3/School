// ignore_for_file: invalid_use_of_protected_member
part of 'student_sign_in_view.dart';

extension _SignInFields on _StudentSignInViewState {
  List<Widget> _fields(AuthProvider auth, bool isBusy) {
    return [
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        value: _guardian,
        onChanged: isBusy ? null : (v) => setState(() => _guardian = v),
        title: const Text(
          'I am a parent or guardian',
          style: TextStyle(color: Colors.white),
        ),
      ),
      AppTextField(
        controller: _identifier,
        label: _guardian
            ? 'Student admission number'
            : 'Username, email or admission number',
        keyboardType: TextInputType.emailAddress,
        validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
      ),
      if (_guardian) ...[
        const SizedBox(height: 16),
        AppTextField(
          controller: _names,
          label: 'Student\u2019s full names',
          validator: (v) =>
              (v == null || v.trim().split(RegExp(r'\s+')).length < 2)
              ? 'Enter the student\u2019s full names'
              : null,
        ),
      ],
      const SizedBox(height: 16),
      AppTextField(
        controller: _password,
        label: _guardian ? 'Student\u2019s password' : 'Password',
        obscureText: true,
        error: auth.lastError,
        validator: (v) => (v == null || v.isEmpty) ? 'Required' : null,
      ),
      if (!_guardian)
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            onPressed: isBusy ? null : _forgotPassword,
            child: const Text('Forgot password?'),
          ),
        ),
    ];
  }
}
