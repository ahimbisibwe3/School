part of 'positions_dialog.dart';

extension _PositionsSuggestions on _PositionsDialogState {
  Widget _suggestions() {
    return StreamBuilder<List<StaffPosition>>(
      stream: widget.repository.watchCustomPositions(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const SizedBox.shrink();
        final have = {
          for (final p in snapshot.data!) p.title.toLowerCase(),
        };
        final remaining = [
          for (final t in suggestedPositions)
            if (!have.contains(t.toLowerCase())) t,
        ];
        if (remaining.isEmpty) return const SizedBox.shrink();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 12),
            const Text(
              'Suggestions (tap to add)',
              style: TextStyle(fontSize: 12, color: AppColors.textMid),
            ),
            const SizedBox(height: 4),
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 100),
              child: SingleChildScrollView(
                child: Wrap(
                  spacing: 6,
                  children: [
                    for (final t in remaining)
                      ActionChip(
                        label: Text(t),
                        onPressed: _busy
                            ? null
                            : () => _addSuggestion(t),
                      ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
