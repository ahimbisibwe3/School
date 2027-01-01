import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/errors/app_failure.dart';
import '../../data/models/class_tuition_change.dart';

/// Opens what each save of a class's setup changed, newest first. Only the
/// Bursar's side, the Principal and the Deputy may read it.
class ClassHistoryButton extends StatelessWidget {
  final Future<List<ClassTuitionChange>> Function() load;
  const ClassHistoryButton({super.key, required this.load});

  @override
  Widget build(BuildContext context) => TextButton.icon(
        onPressed: () => showModalBottomSheet<void>(
          context: context,
          isScrollControlled: true,
          builder: (_) => _HistorySheet(load: load),
        ),
        icon: const Icon(Icons.history),
        label: const Text('Change history'),
      );
}

class _HistorySheet extends StatelessWidget {
  final Future<List<ClassTuitionChange>> Function() load;
  const _HistorySheet({required this.load});

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme;
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.8,
        ),
        child: FutureBuilder<List<ClassTuitionChange>>(
          future: load(),
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: CircularProgressIndicator()),
              );
            }
            final error = snapshot.error;
            if (error != null) {
              return Padding(
                padding: const EdgeInsets.all(24),
                child: Text(error is AppFailure
                    ? error.message
                    : 'Could not load the change history.'),
              );
            }
            final changes = snapshot.data ?? const [];
            if (changes.isEmpty) {
              return const Padding(
                padding: EdgeInsets.all(24),
                child: Text('No changes have been recorded for this class.'),
              );
            }
            return ListView(
              shrinkWrap: true,
              padding: const EdgeInsets.all(16),
              children: [
                Text('Change history', style: style.titleMedium),
                for (final change in changes)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${change.changedAt == null ? 'Just now' : DateFormat('d MMM yyyy, HH:mm').format(change.changedAt!.toLocal())}'
                          '${change.changedByName.isEmpty ? '' : ' · ${change.changedByName}'}',
                          style: style.titleSmall,
                        ),
                        for (final line in change.summary) Text('• $line'),
                      ],
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}
