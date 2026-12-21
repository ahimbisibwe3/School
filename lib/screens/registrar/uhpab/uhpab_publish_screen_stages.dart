// ignore_for_file: invalid_use_of_protected_member
part of 'uhpab_publish_screen.dart';

extension _UhpabPublishStages on _UhpabPublishScreenState {
  List<Widget> _pickStage() {
    final key = _semesterKey;
    return [
      const Text(
        'Publishing is final. Marks become visible to students and the '
        'results rules apply. Nothing is written until you confirm.',
      ),
      const SizedBox(height: 16),
      ListTile(
        contentPadding: EdgeInsets.zero,
        title: const Text('Semester being published'),
        subtitle: Text(key ?? 'Not set. Set it in the Semester calendar.'),
      ),
      FilledButton(
        onPressed: key == null ? null : _load,
        child: const Text('Review what will change'),
      ),
      if (key != null) _figuresButton(key),
    ];
  }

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

  List<Widget> _readiness(PublishPlan plan) {
    final missing = [
      for (final o in plan.work)
        if (o.missed.isNotEmpty)
          '${o.student.name}: ${o.missed.map((m) => m.subjectName).join(', ')}',
    ];
    return [
      _names('No result yet, will be recorded as missed', missing),
      _names('Enrolled but not registered this semester', _unregistered),
    ];
  }

  Widget _names(String title, List<String> names) => ExpansionTile(
        tilePadding: EdgeInsets.zero,
        title: Text('$title (${names.length})'),
        children: [
          for (final name in names) ListTile(dense: true, title: Text(name)),
        ],
      );

  Widget _figuresButton(String key) => Padding(
        padding: const EdgeInsets.only(top: 12),
        child: OutlinedButton(
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => PublicFiguresScreen(semesterKey: key),
            ),
          ),
          child: const Text('Public figures'),
        ),
      );

  List<Widget> _publishingStage() {
    return [
      const Text('Publishing. Keep this screen open.'),
      const SizedBox(height: 12),
      LinearProgressIndicator(
        value: _total == 0 ? null : _done / _total,
      ),
      const SizedBox(height: 8),
      Text('$_done of $_total students done'),
    ];
  }

  List<Widget> _doneStage(BuildContext context, PublishPlan? plan) {
    return [
      Text(
        'Published.',
        style: Theme.of(context).textTheme.titleLarge,
      ),
      if (plan != null) Text(plan.headline),
      const SizedBox(height: 8),
      const Text(
        'Every automatic change was logged with its reason.',
      ),
      if (_semesterKey case final key?) _figuresButton(key),
    ];
  }
}
