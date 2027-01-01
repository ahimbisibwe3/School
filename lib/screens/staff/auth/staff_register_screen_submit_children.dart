part of 'staff_register_screen.dart';

extension _StaffRegisterSubmitChildren on _StaffRegisterScreenState {
  List<Widget> _passwordChildren(BuildContext context, bool google) {
    return [
      if (!google) ...[
        const SizedBox(height: 12),
        AppTextField(
          controller: _password,
          label: 'Password',
          obscureText: true,
          validator: (v) => (v == null || v.length < 6)
              ? 'At least 6 characters'
              : null,
        ),
        const SizedBox(height: 12),
        AppTextField(
          controller: _confirm,
          label: 'Confirm password',
          obscureText: true,
          error: _error,
          validator: (v) => (v == null || v.isEmpty) ? 'Required' : null,
        ),
      ] else if (_error != null) ...[
        const SizedBox(height: 12),
        Text(_error!.message,
            style: TextStyle(color: Theme.of(context).colorScheme.error)),
      ],
    ];
  }

  List<Widget> _submitChildren(bool google) {
    return [
      const SizedBox(height: 20),
      ElevatedButton(
        onPressed: _submitting ? null : _submit,
        child: _submitting
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppColors.primary,
                ),
              )
            : const Text('Send application'),
      ),
      if (google)
        TextButton(
          onPressed: _submitting ? null : _cancelGoogle,
          child: const Text('Cancel and sign out'),
        ),
    ];
  }
}
