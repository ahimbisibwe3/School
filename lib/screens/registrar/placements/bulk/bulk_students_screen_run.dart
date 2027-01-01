// ignore_for_file: invalid_use_of_protected_member
part of 'bulk_students_screen.dart';

extension _BulkPlace on _BulkStudentsScreenState {
  /// Asks for the placement, then sends the marked students in rounds the
  /// Worker can take, and reports who was placed and who was left out.
  Future<void> _place() async {
    final chosen = _chosen(_lastShown);
    if (chosen.isEmpty) return;
    final placement = await showDialog<Map<String, Object>>(
      context: context,
      builder: (_) => BulkPlacementDialog(count: chosen.length),
    );
    if (placement == null || !mounted) return;

    final ids = [for (final e in chosen) e.student!.id];
    final names = {for (final e in chosen) e.student!.id: e.name};
    final requestId = _newRequestId();
    final placed = <String>[];
    final skipped = <PlacementSkipped>[];
    String? stopped;
    final api = NotificationApi();
    setState(() {
      _busy = true;
      _done = 0;
      _total = ids.length;
    });
    try {
      for (var i = 0; i < ids.length; i += maxPlacementRound) {
        final round = await api.assignPlacement(
          requestId: requestId,
          studentIds: ids.sublist(i, min(i + maxPlacementRound, ids.length)),
          placement: placement,
        );
        placed.addAll(round.placed);
        skipped.addAll(round.skipped);
        if (mounted) setState(() => _done = placed.length + skipped.length);
      }
    } on AppFailure catch (e) {
      stopped = e.message;
    } catch (_) {
      stopped = 'Something went wrong. Try again.';
    } finally {
      api.close();
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      _selected.removeAll(placed);
    });
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Placed ${placed.length} of ${ids.length}'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (placed.isNotEmpty)
                const Text('Each of them has a notice, and the placement is on their record.'),
              if (stopped != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    'Stopped: $stopped The rest were not placed.',
                    style: TextStyle(color: Theme.of(context).colorScheme.error),
                  ),
                ),
              if (skipped.isNotEmpty) ...[
                const Padding(
                  padding: EdgeInsets.only(top: 12),
                  child: Text('Left out:'),
                ),
                for (final s in skipped)
                  Text('• ${s.name.isEmpty ? (names[s.studentId] ?? s.studentId) : s.name}: ${s.reason}'),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Done'),
          ),
        ],
      ),
    );
  }
}
