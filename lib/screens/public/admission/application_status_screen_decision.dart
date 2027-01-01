part of 'application_status_screen.dart';

extension _ApplicationStatusScreenStateDecision on _ApplicationStatusScreenState {
  /// What the school has decided, in the applicant's words.
  List<Widget> _decision(ApplicationState state) {
    final heading = Theme.of(context).textTheme.titleMedium;
    return switch (state.stage) {
      'contacted' => [
          const SizedBox(height: 12),
          const Text('The school has contacted you about your application.'),
        ],
      'rejected' => [
          const SizedBox(height: 12),
          Text('Your application was not accepted.', style: heading),
          if (state.reason.isNotEmpty) Text('Reason: ${state.reason}'),
        ],
      'admitted' => [
          const SizedBox(height: 12),
          Text('You have been admitted.', style: heading),
          SelectableText('Your admission number: ${state.admittedNumber}'),
          const SizedBox(height: 4),
          const Text(
            'To create your student account, choose Student on the first '
            'screen, sign in, and enter this number with your full names '
            'and date of birth as on your application.',
          ),
          OutlinedButton.icon(
            onPressed: () => context.go(AppRoutes.welcome),
            icon: const Icon(Icons.login),
            label: const Text('Create your student account'),
          ),
        ],
      _ => const <Widget>[],
    };
  }
}
