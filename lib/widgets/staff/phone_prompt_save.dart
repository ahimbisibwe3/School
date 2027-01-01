// ignore_for_file: invalid_use_of_protected_member
part of 'phone_prompt.dart';

extension _PhonePromptBarStateSave on _PhonePromptBarState {
  Future<void> _save() async {
    final problem = validatePhone(_phone.text);
    if (problem != null) {
      setState(() => _error = problem);
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.onSave(_phone.text.trim());
      // The live record now has a phone, so `needed` turns false by itself.
    } on AppFailure catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Could not save. Check your internet.');
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _bar(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.secondaryContainer,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Add your phone number so the Principal can reach you.',
                style: TextStyle(color: scheme.onSecondaryContainer),
              ),
              const SizedBox(height: 4),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: TextField(
                      controller: _phone,
                      keyboardType: TextInputType.phone,
                      enabled: !_saving,
                      decoration: InputDecoration(
                        labelText: 'Phone',
                        errorText: _error,
                        isDense: true,
                      ),
                      onSubmitted: (_) => _save(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: _saving ? null : _save,
                    child: const Text('Save'),
                  ),
                  TextButton(
                    onPressed:
                        _saving ? null : () => setState(() => _hidden = true),
                    child: const Text('Not now'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
