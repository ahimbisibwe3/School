import 'package:material_ui/material_ui.dart';
import '../../core/errors/app_failure.dart';
import '../../data/models/post_version.dart';
import '../../data/models/public_post.dart';
import '../../data/repositories/public_post_history.dart';
import '../../widgets/common/app_empty_state.dart';
import '../../widgets/common/app_error_display.dart';
import '../../widgets/common/app_loading_indicator.dart';
import 'public_post_widgets.dart';

/// The texts a post had before each edit, oldest first.
class PublicHistoryScreen extends StatefulWidget {
  final PublicPost post;

  const PublicHistoryScreen({super.key, required this.post});

  @override
  State<PublicHistoryScreen> createState() => _PublicHistoryScreenState();
}

class _PublicHistoryScreenState extends State<PublicHistoryScreen> {
  late final Future<List<PostVersion>> _versions =
      PublicPostHistoryRepository().fetchVersions(widget.post.id);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Earlier versions')),
      body: FutureBuilder<List<PostVersion>>(
        future: _versions,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const AppErrorDisplay(
              failure: UnknownFailure('Could not load the earlier versions.'),
            );
          }
          final versions = snapshot.data;
          if (versions == null) return const AppLoadingIndicator();
          if (versions.isEmpty) {
            return const AppEmptyState(
              icon: Icons.history,
              title: 'No earlier versions',
              message: 'This post has not been edited.',
            );
          }
          // Stored ids sort as text, so order by the number.
          final ordered = [...versions]
            ..sort((a, b) => a.version.compareTo(b.version));
          return ListView(
            padding: const EdgeInsets.all(12),
            children: [
              for (final v in ordered)
                Card(
                  child: ListTile(
                    title: Text(v.title),
                    subtitle: Text(
                      '${[
                        'Version ${v.version}',
                        if (v.savedAt != null)
                          'replaced ${formatPostDate(v.savedAt)}',
                        if (v.eventDate != null)
                          'event ${formatPostDate(v.eventDate)}',
                      ].join(' · ')}\n\n${v.body}'
                      '${v.mediaUrl == null ? '' : '\n${v.mediaUrl}'}',
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
