// ignore_for_file: invalid_use_of_protected_member
part of 'balance_dialog.dart';

extension _BalanceDialogBody on _BalanceDialogState {
  Widget _dialog(BuildContext context) {
    return AlertDialog(
      title: Text(widget.row.name),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_hint?.hasRecords == true)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  'Suggested from the records'
                  '${_hint?.tuitionFrom == null ? '' : ' (${_hint?.tuitionFrom})'}. '
                  'Check it and change what is wrong.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('No tuition behind'),
              value: _tuitionClear,
              onChanged: (v) => setState(() => _tuitionClear = v ?? false),
            ),
            if (!_tuitionClear)
              TextField(
                controller: _amount,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Tuition still owed (UGX)',
                ),
              ),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('No requirements behind'),
              value: _itemsClear,
              onChanged: (v) => setState(() => _itemsClear = v ?? false),
            ),
            if (!_itemsClear) ...[
              for (final p in _items)
                PairRow(
                  key: ObjectKey(p),
                  first: p.first,
                  second: p.second,
                  firstLabel: 'Item',
                  secondLabel: 'How many',
                  secondIsNumber: true,
                  onRemove: () => setState(() => _items.remove(p)),
                ),
              TextButton.icon(
                onPressed: _items.length < 40
                    ? () => setState(() => _items.add(DraftPair()))
                    : null,
                icon: const Icon(Icons.add),
                label: const Text('Add an item'),
              ),
            ],
            if (_error != null)
              Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(onPressed: _save, child: const Text('Save')),
      ],
    );
  }
}
