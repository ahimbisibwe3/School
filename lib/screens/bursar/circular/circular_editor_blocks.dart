// ignore_for_file: invalid_use_of_protected_member
part of 'circular_editor_screen.dart';

extension _CircularEditorBlocks on _CircularEditorScreenState {
  Widget _body(BuildContext context, Circular c, List<CircularClass> blocks) {
    final draft = c.isDraft;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (!draft)
          const Padding(
            padding: EdgeInsets.only(bottom: 12),
            child: Text('Published. It cannot be changed any more.'),
          ),
        WordingFields(
          form: _form,
          editable: draft && !_busy,
          onChanged: () => setState(() {}),
        ),
        if (c.scope == CircularScope.student)
          StudentOptions(
            form: _form,
            editable: draft && !_busy,
            onChanged: () => setState(() {}),
          ),
        if (draft)
          FilledButton(
            onPressed: _busy ? null : _saveWording,
            child: const Text('Save wording'),
          ),
        const Divider(height: 32),
        Text('Class fees', style: Theme.of(context).textTheme.titleMedium),
        for (final b in blocks)
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(b.label),
            subtitle: Text('Total ${formatUgx(b.total)}'),
            trailing: IconButton(
              tooltip: 'Download this class as PDF',
              icon: const Icon(Icons.download),
              onPressed: _busy ? null : () => _download(c, [b]),
            ),
            onTap: () => _openClass(b, blocks, draft),
          ),
        if (blocks.isEmpty) const Text('No classes yet.'),
        if (draft)
          TextButton.icon(
            onPressed: () => _openClass(null, blocks, draft),
            icon: const Icon(Icons.add),
            label: const Text('Add a class'),
          ),
        const Divider(height: 32),
        if (blocks.isNotEmpty)
          OutlinedButton.icon(
            onPressed: _busy ? null : () => _download(c, blocks),
            icon: const Icon(Icons.download),
            label: const Text('Download all classes (PDF)'),
          ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: () => context.push(
            AppRoutes.bursarCircularBalances,
            extra: widget.semester,
          ),
          icon: const Icon(Icons.account_balance_wallet),
          label: const Text('Balances from before'),
        ),
        if (!draft) ...[
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: () => context.push(
              AppRoutes.bursarCircularIssue,
              extra: widget.semester,
            ),
            icon: const Icon(Icons.send),
            label: const Text('Give to students'),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: () => context.push(
              AppRoutes.bursarCircularReminders,
              extra: widget.semester,
            ),
            icon: const Icon(Icons.notifications_active),
            label: const Text('Payment reminders'),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: () => context.push(
              AppRoutes.bursarCircularReceipts,
              extra: widget.semester,
            ),
            icon: const Icon(Icons.inventory_2_outlined),
            label: const Text('Requirements received'),
          ),
        ],
        if (draft) ...[
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: _busy ? null : () => _publish(blocks),
            icon: const Icon(Icons.publish),
            label: const Text('Publish'),
          ),
        ],
      ],
    );
  }
}
