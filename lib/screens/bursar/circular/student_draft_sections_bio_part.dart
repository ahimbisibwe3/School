// ignore_for_file: invalid_use_of_protected_member
part of 'student_draft_screen.dart';

extension _StudentDraftSectionsBioPart on _StudentDraftScreenState {
  List<Widget> _bioPart(BuildContext context) => [
    const Divider(height: 32),
    Text(
      'About the student',
      style: Theme.of(context).textTheme.titleMedium,
    ),
    for (final b in _bio)
      Row(
        key: ObjectKey(b),
        children: [
          Switch(value: b.on, onChanged: (v) => setState(() => b.on = v)),
          Expanded(
            flex: 2,
            child: TextField(
              controller: b.label,
              decoration: const InputDecoration(labelText: 'Detail'),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 3,
            child: TextField(
              controller: b.value,
              decoration: const InputDecoration(labelText: 'Value'),
            ),
          ),
          IconButton(
            tooltip: 'Remove',
            icon: const Icon(Icons.close),
            onPressed: () => setState(() {
              _bio.remove(b);
              b.dispose();
            }),
          ),
        ],
      ),
    Align(
      alignment: Alignment.centerLeft,
      child: TextButton.icon(
        onPressed: _bio.length < 20
            ? () => setState(() {
                _bio.add(_BioBox(const DraftBioRow(label: '', value: '')));
              })
            : null,
        icon: const Icon(Icons.add),
        label: const Text('Add a detail'),
      ),
    ),
  ];
}
