import 'package:material_ui/material_ui.dart';
import '../../../widgets/common/app_icon.dart';
import '../../../core/errors/app_failure.dart';
import '../../../data/models/content_item.dart';
import '../../../data/repositories/account_exit_repository.dart';
import '../../../widgets/common/app_empty_state.dart';
import '../../../widgets/common/app_error_display.dart';
import '../../../widgets/common/app_loading_indicator.dart';
import 'hand_over_dialog.dart';

/// Asks which tutor gets a held file, then hands it over. True when the file
/// was handed over (or, for an assistant, the request was sent). Shown from
/// the Departed tutors screen, both inside a tutor's panel and in the list of
/// every held file.
Future<bool> handOverHeldFile(
  BuildContext context,
  AccountExitRepository repository, {
  required String fileId,
  required String subjectId,
  String? topic,
}) async {
  final messenger = ScaffoldMessenger.of(context);
  final tutorId = await showDialog<String>(
    context: context,
    builder: (_) => HandOverDialog(subjectId: subjectId, topic: topic),
  );
  if (tutorId == null) return false;
  try {
    await repository.handOver(fileId, tutorId);
    messenger.showSnackBar(
      const SnackBar(content: Text('File handed over.')),
    );
    return true;
  } on AppFailure catch (e) {
    messenger.showSnackBar(SnackBar(content: Text(e.message)));
    return false;
  }
}

/// Every file the school holds, including those of tutors whose record was
/// already cleared (these cannot be reached from a tutor's panel).
class HeldFilesList extends StatefulWidget {
  final AccountExitRepository exits;

  const HeldFilesList({super.key, required this.exits});

  @override
  State<HeldFilesList> createState() => _HeldFilesListState();
}

class _HeldFilesListState extends State<HeldFilesList> {
  late final _files = widget.exits.watchHeldFiles();

  @override
  Widget build(BuildContext context) => StreamBuilder<List<ContentItem>>(
        stream: _files,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return AppErrorDisplay(
              failure: UnknownFailure(snapshot.error.toString()),
            );
          }
          final files = snapshot.data;
          if (files == null) return const AppLoadingIndicator();
          if (files.isEmpty) {
            return const AppEmptyState(
              icon: Icons.inventory_2,
              title: 'No unassigned work',
              message: 'The files of tutors who leave are listed here, until '
                  'you hand them to a replacement tutor.',
            );
          }
          return ListView(
            children: [
              for (final file in files)
                ListTile(
                  leading: const AppIcon(AppIcons.pageFacingUp),
                  title: Text(file.fileName),
                  subtitle: Text(
                    'From ${file.formerTutorName ?? 'a former tutor'}',
                  ),
                  trailing: TextButton(
                    onPressed: () => handOverHeldFile(
                      context,
                      widget.exits,
                      fileId: file.id,
                      subjectId: file.subjectId,
                      topic: file.topic,
                    ),
                    child: const Text('Hand over'),
                  ),
                ),
            ],
          );
        },
      );
}
