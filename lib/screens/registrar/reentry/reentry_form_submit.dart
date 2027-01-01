part of 'reentry_form.dart';

extension _ReentrySubmit on ReentryForm {
  List<Widget> _numberAndSubmit(BuildContext context) {
    return [
      TextField(
        controller: number,
        textCapitalization: TextCapitalization.characters,
        decoration: const InputDecoration(
          labelText: 'New admission number',
          helperText: 'Suggested from the intake; you can change it.',
        ),
      ),
      if (error != null)
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Text(
            error!,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        ),
      const SizedBox(height: 16),
      FilledButton(
        onPressed: busy ? null : onSubmit,
        child: const Text('Re-enter student'),
      ),
      if (busy) const LinearProgressIndicator(),
    ];
  }
}
