part of 'positions_dialog.dart';

extension _PositionsLists on _PositionsDialogState {
  Widget _customList() {
    return StreamBuilder<List<StaffPosition>>(
      stream: widget.repository.watchCustomPositions(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Text('Could not load positions.');
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final positions = snapshot.data!;
        if (positions.isEmpty) {
          return const Text('No custom positions yet.');
        }
        return ListView.builder(
          shrinkWrap: true,
          itemCount: positions.length,
          itemBuilder: (context, i) => ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            title: Text(positions[i].title),
            trailing: IconButton(
              icon: const Icon(Icons.delete_outline),
              tooltip: 'Remove',
              onPressed: _busy ? null : () => _remove(positions[i]),
            ),
          ),
        );
      },
    );
  }

  Widget _addRow() {
    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: _controller,
            enabled: !_busy,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: 'New position (e.g. Askari)',
            ),
            onSubmitted: (_) => _add(),
          ),
        ),
        IconButton(
          icon: const Icon(Icons.add_circle),
          tooltip: 'Add',
          onPressed: _busy ? null : _add,
        ),
      ],
    );
  }
}
