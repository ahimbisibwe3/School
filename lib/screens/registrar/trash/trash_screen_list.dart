// ignore_for_file: invalid_use_of_protected_member
part of 'trash_screen.dart';

extension _TrashScreenStateList on _TrashScreenState {
  Widget _list(List<TrashItem> shown, List<TrashItem> chosen) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SemesterEndCard(repository: _repository),
        const SizedBox(height: 16),
        TextField(
          decoration: const InputDecoration(
            prefixIcon: AppIcon(AppIcons.magnifyingGlassTiltedLeft),
            labelText: 'Search by type, name or date (2026-12)',
          ),
          onChanged: (v) => setState(() => _query = v),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: [
            ChoiceChip(
              label: const Text('All'),
              selected: _kind == null,
              onSelected: (_) => setState(() => _kind = null),
            ),
            for (final k in TrashKind.values)
              ChoiceChip(
                label: Text(k.label),
                selected: _kind == k,
                onSelected: (_) => setState(() => _kind = k),
              ),
          ],
        ),
        const SizedBox(height: 8),
        if (shown.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 24),
            child: Text('Trash is empty.'),
          )
        else ...[
          Row(
            children: [
              TextButton(
                onPressed: () => setState(() {
                  _selected
                    ..clear()
                    ..addAll(shown.map((i) => i.id));
                }),
                child: const Text('Select all shown'),
              ),
              if (chosen.isNotEmpty)
                TextButton(
                  onPressed: () => setState(_selected.clear),
                  child: const Text('Clear'),
                ),
            ],
          ),
          if (chosen.isNotEmpty)
            Row(
              children: [
                FilledButton(
                  onPressed: _busy ? null : () => _restore(chosen),
                  child: Text('Restore (${chosen.length})'),
                ),
                const SizedBox(width: 8),
                TextButton(
                  onPressed:
                      _busy ? null : () => _empty(chosen, everything: false),
                  child: Text('Delete for good (${chosen.length})'),
                ),
              ],
            ),
          for (final item in shown)
            CheckboxListTile(
              key: ValueKey(item.id),
              value: _selected.contains(item.id),
              onChanged: _busy
                  ? null
                  : (on) => setState(() {
                        on == true
                            ? _selected.add(item.id)
                            : _selected.remove(item.id);
                      }),
              title: Text(item.label),
              subtitle: Text(
                '${item.kind.label} · deleted '
                '${SemesterEnd.format(item.deletedAt)}',
              ),
            ),
        ],
      ],
    );
  }
}
