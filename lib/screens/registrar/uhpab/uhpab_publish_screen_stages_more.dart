part of 'uhpab_publish_screen.dart';

// ignore_for_file: invalid_use_of_protected_member

extension _UhpabPublishStagesMore on _UhpabPublishScreenState {
  List<Widget> _summaryStage(PublishPlan? plan) {
    return [
      Text('Semester starting $_semesterKey'),
      const SizedBox(height: 8),
      if (_alreadyRecorded)
        const Text(
          'This semester is already published. Nothing more can be '
          'recorded.',
        ),
      if (plan != null && plan.work.isEmpty)
        const Text('Nothing to publish for this semester.')
      else if (plan != null)
        PublishSummaryCard(plan: plan),
      if (plan != null) ..._readiness(plan),
      const SizedBox(height: 16),
      Row(
        children: [
          TextButton(
            onPressed: () => setState(() => _stage = _Stage.pick),
            child: const Text('Back'),
          ),
          const Spacer(),
          FilledButton(
            onPressed: plan == null || plan.work.isEmpty || _alreadyRecorded
                ? null
                : () => setState(() => _stage = _Stage.confirm),
            child: const Text('Continue'),
          ),
        ],
      ),
    ];
  }
}
