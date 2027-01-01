// ignore_for_file: invalid_use_of_protected_member
part of 'uhpab_publish_screen.dart';

extension _UhpabPublishConfirm on _UhpabPublishScreenState {
  List<Widget> _confirmStage(BuildContext context, PublishPlan? plan) {
    return [
      if (plan != null)
        Text(
          plan.headline,
          style: Theme.of(context).textTheme.titleMedium,
        ),
      const SizedBox(height: 12),
      const Card(
        child: Padding(
          padding: EdgeInsets.all(12),
          child: Text(
            'Cannot be undone. Students see results at once and status '
            'changes apply now. Later corrections are flagged.',
          ),
        ),
      ),
      CheckboxListTile(
        contentPadding: EdgeInsets.zero,
        controlAffinity: ListTileControlAffinity.leading,
        value: _verified,
        onChanged: (v) => setState(() => _verified = v ?? false),
        title: const Text('I have verified the marks'),
      ),
      TextField(
        controller: _typed,
        textCapitalization: TextCapitalization.characters,
        onChanged: (_) => setState(() {}),
        decoration: const InputDecoration(
          labelText: 'Type $kPublishWord to confirm',
        ),
      ),
      const SizedBox(height: 16),
      Row(
        children: [
          TextButton(
            onPressed: () => setState(() => _stage = _Stage.summary),
            child: const Text('Back'),
          ),
          const Spacer(),
          FilledButton(
            onPressed: _canPublish ? _publish : null,
            child: const Text('Publish'),
          ),
        ],
      ),
    ];
  }
}
