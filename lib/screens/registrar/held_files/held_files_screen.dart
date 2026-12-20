import 'package:material_ui/material_ui.dart';
import '../../../core/errors/app_failure.dart';
import '../../../data/models/content_item.dart';
import '../../../data/repositories/account_exit_repository.dart';
import '../../../widgets/common/app_empty_state.dart';
import '../../../widgets/common/app_error_display.dart';
import '../../../widgets/common/app_loading_indicator.dart';
import 'hand_over_dialog.dart';

/// Hand held files to a tutor of the subject.
class HeldFilesScreen extends StatefulWidget {
  const HeldFilesScreen({super.key});

  @override
  State<HeldFilesScreen> createState() => _HeldFilesScreenState();
}

class _HeldFilesScreenState extends State<HeldFilesScreen> {
  final _repository = AccountExitRepository();
  late final _files = _repository.watchHeldFiles();

  Future<void> _handOver(ContentItem file) async {
    final messenger = ScaffoldMessenger.of(context);
    final tutorId = await showDialog<String>(
      context: context,
      builder: (_) => HandOverDialog(
        subjectId: file.subjectId,
        topic: file.topic,
      ),
    );
    if (tutorId == null) return;
    try {
      await _repository.handOver(file.id, tutorId);
      messenger.showSnackBar(
        const SnackBar(content: Text('File handed over.')),
      );
    } on AppFailure catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Unassigned work')),
        body: StreamBuilder<List<ContentItem>>(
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
                message: 'The files of tutors who leave are listed here, until you hand them to a replacement tutor.',
              );
            }
            return ListView(
              children: [
                for (final file in files)
                  ListTile(
                    leading: const Icon(Icons.description),
                    title: Text(file.fileName),
                    subtitle: Text(
                      'From ${file.formerTutorName ?? 'a former tutor'}',
                    ),
                    trailing: TextButton(
                      onPressed: () => _handOver(file),
                      child: const Text('Hand over'),
                    ),
                  ),
              ],
            );
          },
        ),
      );
}
