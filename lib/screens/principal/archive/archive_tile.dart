import 'package:material_ui/material_ui.dart';
import '../../../core/errors/app_failure.dart';
import '../../../data/models/termination.dart';
import '../../public/public_post_widgets.dart';

part 'archive_tile_act.dart';

/// One terminated person in the Archive.
class ArchiveTile extends StatelessWidget {
  final String name;
  final String detail;
  final Termination? termination;
  final bool canManage;
  /// Null when the viewer cannot reinstate: only the Leading Director does.
  final Future<void> Function()? onReinstate;
  final Future<void> Function() onClear;

  /// Tutors only: moves any files still in their name to the school.
  final Future<void> Function()? onHoldFiles;

  const ArchiveTile({
    super.key,
    required this.name,
    required this.detail,
    required this.termination,
    required this.canManage,
    this.onReinstate,
    required this.onClear,
    this.onHoldFiles,
  });

  @override
  Widget build(BuildContext context) {
    final ending = termination;
    return ListTile(
      title: Text(name),
      subtitle: Text(
        [
          detail,
          if (ending != null)
            '${ending.reason.label}'
                '${ending.at == null ? '' : ' · ${formatPostDate(ending.at)}'}',
          if (ending != null && ending.note.isNotEmpty) ending.note,
        ].join('\n'),
      ),
      trailing: !canManage
          ? null
          : PopupMenuButton<String>(
              onSelected: (choice) => _act(context, choice),
              itemBuilder: (_) => [
                if (onReinstate != null)
                  const PopupMenuItem(
                    value: 'reinstate',
                    child: Text('Reinstate'),
                  ),
                if (onHoldFiles != null)
                  const PopupMenuItem(
                    value: 'hold',
                    child: Text('Hold files'),
                  ),
                const PopupMenuItem(value: 'clear', child: Text('Clear')),
              ],
            ),
    );
  }
}
