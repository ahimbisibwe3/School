import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/models/content_item.dart';
import '../../../data/models/subject.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/content_provider.dart';
import '../../../widgets/common/app_empty_state.dart';
import '../../../widgets/common/app_error_display.dart';
import '../../../widgets/common/app_loading_indicator.dart';
import 'archive_item_tile.dart';

part 'tutor_archive_screen_resolve_subject.dart';

/// Tutor's archive for a subject: unarchive, or permanently delete (confirmed).
class TutorArchiveScreen extends StatefulWidget {
  const TutorArchiveScreen({super.key});

  @override
  State<TutorArchiveScreen> createState() => _TutorArchiveScreenState();
}

class _TutorArchiveScreenState extends State<TutorArchiveScreen> {

  // --- Build ---

  @override
  Widget build(BuildContext context) {
    final subject = _resolveSubject();

    if (subject == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Archive')),
        body: const AppErrorDisplay(
          failure: UnknownFailure(
            'No subject selected. Please go back and choose a subject '
            'from your dashboard.',
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text('Archive — ${subject.name}')),
      body: StreamBuilder<List<ContentItem>>(
        stream: context.read<ContentProvider>().watchArchive(subject.id),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const AppLoadingIndicator();
          }

          if (snapshot.hasError) {
            return AppErrorDisplay(
              failure: UnknownFailure(snapshot.error.toString()),
            );
          }

          final items = snapshot.data ?? [];
          if (items.isEmpty) {
            return const AppEmptyState(
              icon: Icons.archive_outlined,
              title: 'No archived files',
              message:
                  'Archived files appear here. Students cannot see them; '
                  'restore any time.',
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.symmetric(vertical: 8),
            itemCount: items.length,
            separatorBuilder: (_, __) =>
                const Divider(height: 1, indent: 72),
            itemBuilder: (context, index) {
              return ArchiveItemTile(
                item: items[index],
                canManage: items[index].isOwnedBy(
                  context.read<AuthProvider>().firebaseUser?.uid,
                ),
                onUnarchive: () => _unarchive(items[index].id),
                onDelete: () => _confirmAndDelete(items[index]),
              );
            },
          );
        },
      ),
    );
  }
}

// --- Sub-widgets ---
