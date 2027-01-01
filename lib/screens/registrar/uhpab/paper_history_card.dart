import 'package:material_ui/material_ui.dart';
import '../../../data/models/uhpab_attempt.dart';

/// One paper's sittings, oldest first, and where the paper stands.
class PaperHistoryCard extends StatelessWidget {
  final String paperName;
  final List<UhpabAttempt> sittings;
  final AttemptsLedger ledger;
  final String subjectId;

  /// Corrects a stored pass or fail; null when the viewer cannot edit.
  final void Function(UhpabAttempt sitting)? onCorrect;

  const PaperHistoryCard({
    super.key,
    required this.paperName,
    required this.sittings,
    required this.ledger,
    required this.subjectId,
    this.onCorrect,
  });

  String get _standing {
    if (ledger.passed(subjectId)) return 'Passed';
    if (ledger.exhausted(subjectId)) {
      return 'Failed $kFailedAttemptsLimit times: no more sittings';
    }
    return 'To be passed: carried as a retake';
  }

  String _line(UhpabAttempt a) {
    if (a.legacy) {
      return 'Attempt 1 · ${a.summary} · typed before sittings were recorded';
    }
    final which = a.attempt == null ? 'Not sat' : 'Attempt ${a.attempt}';
    return '$which · Year ${a.sittingYear}, Semester ${a.sittingSemester}'
        ' · ${a.summary}';
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(paperName, style: Theme.of(context).textTheme.titleMedium),
            Text(
              '${ledger.attemptsUsed(subjectId)} attempt(s) used, '
              '${ledger.failedAttempts(subjectId)} failed · $_standing',
            ),
            const SizedBox(height: 8),
            for (final a in sittings)
              Row(
                children: [
                  Expanded(child: Text(_line(a))),
                  if (onCorrect != null &&
                      !a.legacy &&
                      a.outcome != SittingOutcome.missed)
                    TextButton(
                      onPressed: () => onCorrect!(a),
                      child: const Text('Correct'),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
