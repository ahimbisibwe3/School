import 'package:material_ui/material_ui.dart';

import '../../../data/models/admission.dart';

/// Where the application stands after payment: the interview and, once
/// admitted, the admission letter. Also lets the applicant ask their phone to
/// be told when something changes.
class ApplicantProgress extends StatelessWidget {
  final ApplicationState state;
  final bool notifyOn;
  final VoidCallback? onNotify;

  const ApplicantProgress({
    super.key,
    required this.state,
    required this.notifyOn,
    required this.onNotify,
  });

  Widget _block(BuildContext context, String title, List<Widget> children) =>
      Padding(
        padding: const EdgeInsets.only(top: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 4),
            ...children,
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    final interview = state.interview;
    final letter = state.admission;
    // The headline (admitted, not accepted, contacted) is shown above.
    final closed = state.stage == 'rejected' || state.stage == 'admitted';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (letter != null) ...[
          _block(context, 'Your admission', [
            Text('Semester: ${letter.semester}'),
            Text('Class: ${letter.className}'),
            Text('Starting date: ${letter.startDate}'),
          ]),
          _block(context, 'Subjects', [
            for (final subject in letter.subjects) Text('• $subject'),
          ]),
          if (letter.requirements.isNotEmpty)
            _block(context, 'What to bring', [Text(letter.requirements)]),
          if (letter.schoolInfo.isNotEmpty)
            _block(context, 'School information', [Text(letter.schoolInfo)]),
        ] else if (!closed)
          _block(context, 'Interview', [
            Text(interview != null && interview.passed
                ? 'You passed the interview. The Registrar will send your '
                    'admission details here.'
                : 'The Registrar will tell you here once your interview '
                    'result is recorded.'),
          ]),
        if (!closed)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: OutlinedButton.icon(
              onPressed: notifyOn ? null : onNotify,
              icon: Icon(notifyOn
                  ? Icons.notifications_active
                  : Icons.notifications_none),
              label: Text(notifyOn
                  ? 'This device will be told'
                  : 'Tell me when it changes'),
            ),
          ),
      ],
    );
  }
}
