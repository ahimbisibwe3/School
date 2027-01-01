// ignore_for_file: invalid_use_of_protected_member

part of 'apply_screen.dart';

extension _ApplyViews on _ApplyScreenState {
  Widget _restoredNotice() => Card(
    child: Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'We kept what you typed last time. Add your passport photo, '
            'documents and payment screenshot again.',
          ),
          TextButton(
            onPressed: () async {
              final router = GoRouter.of(context);
              await AdmissionDraftStore.clear();
              // A new screen, so nothing from the old form is left.
              router.pushReplacement(AppRoutes.publicApply);
            },
            child: const Text('Start again'),
          ),
        ],
      ),
    ),
  );

  Widget _heading(String text) => Padding(
    padding: const EdgeInsets.only(top: 12, bottom: 8),
    child: Text(text, style: Theme.of(context).textTheme.titleMedium),
  );

  Widget _field(
    TextEditingController controller,
    String label, {
    TextInputType type = TextInputType.text,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: AppTextField(
      controller: controller,
      label: label,
      keyboardType: type,
    ),
  );

  Widget _formBody() => ListView(
    controller: _scroll,
    padding: const EdgeInsets.all(16),
    children: [
      if (_restored) _restoredNotice(),
      LinearProgressIndicator(value: (_step + 1) / 4),
      const SizedBox(height: 8),
      Text('Step ${_step + 1} of 4: ${_stepNames[_step]}'),
      ...switch (_step) {
        0 => _programmeStep(),
        1 => _personalStep(),
        2 => _gradesStep(),
        _ => _paymentStep(),
      },
      if (_error != null) AppInlineError(failure: _error!),
      const SizedBox(height: 16),
      ElevatedButton(
        onPressed: _sending ? null : _next,
        child: _sending
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : Text(_step == 3 ? 'Submit application' : 'Next'),
      ),
    ],
  );
}
