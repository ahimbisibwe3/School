// ignore_for_file: invalid_use_of_protected_member
part of 'bursar_bulk_tuition_screen.dart';

extension _BursarBulkTuitionDetails on _BursarBulkTuitionScreenState {
  List<Widget> _details(BuildContext context) {
    final style = Theme.of(context).textTheme.titleSmall;
    return [
      Text('Fees', style: style),
      const SizedBox(height: 8),
      for (var i = 0; i < _lines.length; i++)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Row(
            children: [
              Expanded(
                flex: 3,
                child: TextField(
                  controller: _lines[i].name,
                  readOnly: !_editing,
                  enabled: !_busy,
                  decoration: const InputDecoration(labelText: 'Fee'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 2,
                child: TextField(
                  controller: _lines[i].amount,
                  readOnly: !_editing,
                  enabled: !_busy,
                  keyboardType: TextInputType.number,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(labelText: 'UGX'),
                ),
              ),
              if (_editing)
                IconButton(
                  tooltip: 'Remove this fee',
                  onPressed: () => setState(() => _lines.removeAt(i).dispose()),
                  icon: const Icon(Icons.close),
                ),
            ],
          ),
        ),
      if (_editing)
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: () => setState(() => _lines.add(_LineEdit())),
            icon: const Icon(Icons.add),
            label: const Text('Add a fee'),
          ),
        ),
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Text(
          'Semester tuition: ${formatUgx(_total)}'
          '${_saved != null && _editing ? ' (was ${formatUgx(_saved!)})' : ''}',
          style: style,
        ),
      ),
      const SizedBox(height: 16),
      Text('Requirements to bring', style: style),
      const SizedBox(height: 8),
      if (_requirements.isEmpty && !_editing) const Text('None.'),
      for (var i = 0; i < _requirements.length; i++) ...[
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Row(
            children: [
              Expanded(
                flex: 3,
                child: TextField(
                  controller: _requirements[i].name,
                  readOnly: !_editing,
                  enabled: !_busy,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(labelText: 'Item'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 2,
                child: TextField(
                  controller: _requirements[i].quantity,
                  readOnly: !_editing,
                  enabled: !_busy,
                  decoration: const InputDecoration(labelText: 'Quantity'),
                ),
              ),
              if (_editing)
                IconButton(
                  tooltip: 'Remove this item',
                  onPressed: () =>
                      setState(() => _requirements.removeAt(i).dispose()),
                  icon: const Icon(Icons.close),
                ),
            ],
          ),
        ),
      if (_editing && _requirements[i].requirement.isReams)
        _paperChoice(_requirements[i]),
      ],
      if (_editing)
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: () =>
                setState(() => _requirements.add(_RequirementEdit())),
            icon: const Icon(Icons.add),
            label: const Text('Add an item'),
          ),
        ),
      if (_isIntakeClass) ...[
        const SizedBox(height: 16),
      Text('Extra items for new students', style: style),
      const SizedBox(height: 8),
      if (_newItems.isEmpty && !_editing) const Text('None.'),
      for (var i = 0; i < _newItems.length; i++) ...[
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Row(
            children: [
              Expanded(
                flex: 3,
                child: TextField(
                  controller: _newItems[i].name,
                  readOnly: !_editing,
                  enabled: !_busy,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(labelText: 'Item'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 2,
                child: TextField(
                  controller: _newItems[i].quantity,
                  readOnly: !_editing,
                  enabled: !_busy,
                  decoration: const InputDecoration(labelText: 'Quantity'),
                ),
              ),
              if (_editing)
                IconButton(
                  tooltip: 'Remove this item',
                  onPressed: () =>
                      setState(() => _newItems.removeAt(i).dispose()),
                  icon: const Icon(Icons.close),
                ),
            ],
          ),
        ),
      if (_editing && _newItems[i].requirement.isReams)
        _paperChoice(_newItems[i]),
      ],
      if (_editing)
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: () =>
                setState(() => _newItems.add(_RequirementEdit())),
            icon: const Icon(Icons.add),
            label: const Text('Add an item'),
          ),
        ),
      ],
      const SizedBox(height: 8),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: const Text('Auto-confirm for the Registrar'),
        subtitle: Text(
          _autoConfirm
              ? 'On: the Registrar sends admission letters with this tuition '
                  'and these requirements without waiting for you.'
              : 'Off: the Registrar waits for you to confirm each admission '
                  'letter.',
        ),
        value: _autoConfirm,
        onChanged: _editing && !_busy
            ? (v) => setState(() => _autoConfirm = v)
            : null,
      ),
    ];
  }
}
