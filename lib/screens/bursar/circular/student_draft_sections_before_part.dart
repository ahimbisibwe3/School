// ignore_for_file: invalid_use_of_protected_member
part of 'student_draft_screen.dart';

extension _StudentDraftSectionsBeforePart on _StudentDraftScreenState {
  List<Widget> _beforePart(BuildContext context) => _part('before', [
    if (widget.suggestion?.hasRecords == true)
      Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(
          'Suggested from the records'
          '${widget.suggestion?.tuitionFrom == null ? '' : ' (${widget.suggestion?.tuitionFrom})'}. '
          'Check it and change what is wrong.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ),
    if (!_balanceOn)
      Align(
        alignment: Alignment.centerLeft,
        child: OutlinedButton(
          onPressed: () => setState(() => _balanceOn = true),
          child: const Text('Fill in what he owes from before'),
        ),
      )
    else ...[
      CheckboxListTile(
        contentPadding: EdgeInsets.zero,
        title: const Text('No tuition behind'),
        value: _tuitionClear,
        onChanged: (v) => setState(() => _tuitionClear = v ?? false),
      ),
      if (!_tuitionClear)
        TextField(
          controller: _owed,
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
        ..._rows(_owedItems, 'Item', 'How many', number: true),
        _add('Add an item', _owedItems),
      ],
    ],
  ]);
}
