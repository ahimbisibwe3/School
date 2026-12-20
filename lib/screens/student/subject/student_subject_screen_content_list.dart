part of 'student_subject_screen.dart';

extension _SubjectContentList on _StudentSubjectScreenState {
  Widget _contentList(BuildContext context, Subject subject) {
    return StreamBuilder<List<ContentItem>>(
      stream: context
          .read<ContentProvider>()
          .watchMainList(subject.id),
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
                'No files have been uploaded for this subject. '
                'Check back later.',
          );
        }

        if (items.isEmpty) {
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
            final item = items[index];
            return ContentItemTile(
              item: item,
              onTap: () => _downloadAndOpen(item),
              onAsk: () => askAboutFile(context, item),
            );
          },
        );
      },
    );
  }
}
