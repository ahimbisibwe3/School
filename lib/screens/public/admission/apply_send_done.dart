part of 'apply_screen.dart';

extension _ApplySendDone on _ApplyScreenState {
  Widget _done() => ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const AppIcon(AppIcons.checkMarkButton, size: 56, color: AppColors.success),
          const SizedBox(height: 12),
          const Text('Application submitted', textAlign: TextAlign.center),
          const SizedBox(height: 12),
          SelectableText(
            _reference!,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 8),
          Text(
            'Write this number down. You need it, with your phone number, to '
            'check your application.\n\n'
            '${_form.payMethod == 'school' ? 'Pay the application fee at the school.' : 'The school will check your payment. Your receipt is available once it is confirmed.'}',
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: () => saveToPhone(
              context,
              'Application $_reference.pdf',
              _pdf(),
            ),
            icon: const Icon(Icons.download),
            label: const Text('Download application (PDF)'),
          ),
          OutlinedButton.icon(
            onPressed: () =>
                openToPrint(context, 'Application $_reference.pdf', _pdf()),
            icon: const AppIcon(AppIcons.print),
            label: const Text('Open to print'),
          ),
          const Text(
            'You can get this again later from Application status.',
            textAlign: TextAlign.center,
          ),
          TextButton(
            onPressed: () =>
                context.pushReplacement(AppRoutes.publicApplicationStatus),
            child: const Text('Check application status'),
          ),
        ],
      );
}
