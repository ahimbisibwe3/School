part of 'tutor_subject_screen.dart';

extension _TutorSubjectContentList on _TutorSubjectScreenState {
  Widget _contentList(BuildContext context, Subject subject) {
    return Expanded(
      child: StreamBuilder<List<ContentItem>>(
        stream:
            context.read<ContentProvider>().watchMainList(subject.id),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const AppLoadingIndicator();
          }

          if (snapshot.hasError) {
            return AppErrorDisplay(
              failure: UnknownFailure(snapshot.error.toString()),
            );
          }

          final allItems = snapshot.data ?? [];

          // Client-side filter by content type
          final items = allItems
              .where((i) =>
                  ContentTypeFilterChips.matches(i, _activeCategory) &&
                  matchesTopicFilter(i, _topicFilter))
              .toList();

          if (allItems.isEmpty) {
            return const AppEmptyState(
              icon: Icons.folder_open,
              title: 'No content yet',
              message:
                  'Tap the upload icon to add files. Students see them once '
                  'uploaded.',
            );
          }

          if (items.isEmpty) {
            // All items exist but none match the active filter
            return const AppEmptyState(
              icon: Icons.filter_list_off,
              title: 'No matching files',
              message:
                  'No files match the selected filters. '
                  'Try "All" or pick a different filter.',
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.symmetric(vertical: 8),
            itemCount: items.length,
            separatorBuilder: (_, __) =>
                const Divider(height: 1, indent: 72),
            itemBuilder: (context, index) {
              return ContentItemTile(
                item: items[index],
                canArchive: items[index].isOwnedBy(
                  context.read<AuthProvider>().firebaseUser?.uid,
                ),
                onTap: () => _downloadAndOpen(items[index]),
                onArchive: () => _archive(items[index].id),
                onDownload: () => _downloadAndOpen(items[index]),
                onChangeCategory: () => _changeCategory(items[index]),
              );
            },
          );
        },
      ),
    );
  }
}
